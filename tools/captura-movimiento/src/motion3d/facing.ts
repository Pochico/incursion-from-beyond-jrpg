import type { Landmark, LandmarkSet } from '../tracking/types.ts';

/**
 * Corrige la orientación que da MediaPipe antes de suavizar.
 *
 * MediaPipe Pose está entrenado casi siempre con la persona de frente: de
 * espaldas suele etiquetar el cuerpo como si mirase a la cámara (izquierda y
 * derecha cambiadas y la profundidad del revés), y en cualquier postura puede
 * cambiar las etiquetas un fotograma suelto. Si eso llega al suavizado, los
 * brazos y las piernas cruzan el cuerpo y el muñeco gira a lo loco.
 *
 * Por cada fotograma se comparan dos lecturas: la de MediaPipe y la «de
 * espaldas» (izquierda ↔ derecha y profundidad invertida; en la imagen se ve
 * exactamente igual). Gana la que mejor sigue al fotograma anterior, con dos
 * pistas más: si se ve la cara, está de frente; si el torso se ve ancho y no
 * se ve la cara, de espaldas. Para no parpadear, cambiar de lectura exige una
 * ventaja clara (HYSTERESIS) o que se repita.
 */

/** Pares izquierda/derecha de los 33 puntos de MediaPipe Pose. */
export const MIRROR_PAIRS: ReadonlyArray<readonly [number, number]> = [
  [1, 4], [2, 5], [3, 6], [7, 8], [9, 10], [11, 12], [13, 14], [15, 16], [17, 18],
  [19, 20], [21, 22], [23, 24], [25, 26], [27, 28], [29, 30], [31, 32],
];
const MIRROR: number[] = Array.from({ length: 33 }, (_, i) => i);
for (const [a, b] of MIRROR_PAIRS) { MIRROR[a] = b; MIRROR[b] = a; }

/** Puntos del cuerpo que cuentan para la continuidad (hombros a pies). */
const BODY = [11, 12, 13, 14, 15, 16, 23, 24, 25, 26, 27, 28];
const FACE = [0, 2, 5];
/** Coste extra que necesita la otra lectura para ganar (en metros sumados). */
const HYSTERESIS = 0.12;
/** Fotogramas seguidos en que la otra lectura gana por poco para cambiar igualmente. */
const PERSIST = 3;
/** Peso de las pistas de cara y anchura del torso frente a la continuidad. */
const CUE_WEIGHT = 0.35;

const visible = (p?: Landmark) => p ? Math.max(0, Math.min(1, p.visibility ?? 1, p.presence ?? 1)) : 0;

/** La misma imagen leída de espaldas: etiquetas izquierda/derecha cambiadas y profundidad invertida. */
export function mirrorBack(points: Landmark[]): Landmark[] {
  if (points.length < 33) return points.map(p => ({ ...p }));
  return points.map((_, i) => {
    const source = points[MIRROR[i]];
    return { ...source, z: -source.z };
  });
}

export class FacingTracker {
  /** true si el fotograma devuelto está leído de espaldas respecto a MediaPipe. */
  flipped = false;
  private previous: Landmark[] | null = null;
  private pending = 0;
  /** Signo de (hombro izq. − hombro der.) en la imagen cuando está de frente (vídeo espejado = −1). */
  private frontSign = 1;
  private frontVotes = 0;

  process(set: LandmarkSet): LandmarkSet {
    const world = set.poseWorld, image = set.pose;
    if (world.length < 33 || image.length < 33) return set;
    const backWorld = mirrorBack(world);
    const keepCost = this.continuity(world) + CUE_WEIGHT * this.cue(image, false);
    const flipCost = this.continuity(backWorld) + CUE_WEIGHT * this.cue(image, true);
    const currentCost = this.flipped ? flipCost : keepCost;
    const otherCost = this.flipped ? keepCost : flipCost;
    if (otherCost + HYSTERESIS < currentCost) {
      this.flipped = !this.flipped;
      this.pending = 0;
    } else if (otherCost < currentCost) {
      if (++this.pending >= PERSIST) { this.flipped = !this.flipped; this.pending = 0; }
    } else {
      this.pending = 0;
    }
    const chosenWorld = this.flipped ? backWorld : world;
    this.previous = chosenWorld.map(p => ({ ...p }));
    if (!this.flipped) return set;
    return { ...set, poseWorld: backWorld, pose: mirrorBack(image) };
  }

  /** Distancia media del cuerpo respecto al fotograma anterior (0 si es el primero). */
  private continuity(world: Landmark[]): number {
    if (!this.previous) return 0;
    let sum = 0, weight = 0;
    for (const i of BODY) {
      const a = world[i], b = this.previous[i];
      const w = Math.min(visible(a), visible(b));
      if (w <= 0.2) continue;
      sum += w * Math.hypot(a.x - b.x, a.y - b.y, a.z - b.z);
      weight += w;
    }
    return weight > 0 ? (sum / weight) * BODY.length * 0.25 : 0;
  }

  /**
   * 0 si la lectura cuadra con lo que se ve, 1 si lo contradice claramente.
   * De frente, el hombro izquierdo queda a la derecha de la imagen (frontSign);
   * si la lectura dice lo contrario, es de espaldas.
   */
  private cue(image: Landmark[], flip: boolean): number {
    const ls = image[11], rs = image[12], lh = image[23], rh = image[24];
    if (visible(ls) < 0.5 || visible(rs) < 0.5) return 0;
    const torsoHeight = Math.hypot((ls.x + rs.x - lh.x - rh.x) / 2, (ls.y + rs.y - lh.y - rh.y) / 2) || 1e-6;
    const width = Math.abs(ls.x - rs.x) / torsoHeight;
    if (width < 0.35) return 0;   // de perfil: la imagen no dice nada
    const face = FACE.reduce((s, i) => s + visible(image[i]), 0) / FACE.length;
    // Lado del hombro izquierdo en esta lectura (al leer de espaldas, el «izquierdo» es el otro).
    const leftOnRight = Math.sign(flip ? rs.x - ls.x : ls.x - rs.x);
    const readsFront = leftOnRight === this.frontSign;
    if (!flip && face > 0.85 && width > 0.6) this.learnFrontSign(Math.sign(ls.x - rs.x));
    const strength = Math.min(1, (width - 0.35) / 0.4);
    if (face > 0.7) return readsFront ? 0 : strength;          // se ve la cara: de frente
    if (face < 0.3) return readsFront ? strength * 0.6 : 0;    // no se ve: de espaldas, pista más débil
    return 0;
  }

  /** Aprende si el vídeo está espejado (cámara delantera) con los fotogramas claros de frente. */
  private learnFrontSign(sign: number): void {
    if (sign === 0) return;
    this.frontVotes = Math.max(-20, Math.min(20, this.frontVotes + sign));
    if (Math.abs(this.frontVotes) >= 5) this.frontSign = Math.sign(this.frontVotes);
  }
}
