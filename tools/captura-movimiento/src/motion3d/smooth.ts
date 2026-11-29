import { Quaternion } from 'three';
import { HUMANOID_BONES, HUMANOID_PARENTS } from './types.ts';
import type { Bone3D, Motion3DFrame, Quat } from './types.ts';

/**
 * Suavizado del giro del tronco después de analizar el vídeo entero.
 *
 * La profundidad que estima MediaPipe con una sola cámara tiembla, y con ella
 * la orientación de caderas, pecho y cabeza: el muñeco «gira torpe». Como el
 * análisis no es en directo, se filtra hacia delante y luego hacia atrás (sin
 * retraso): un filtro «one euro» sobre el giro, que suaviza mucho cuando el
 * cuerpo está casi quieto y apenas cuando gira de verdad.
 *
 * Brazos y piernas conservan su dirección medida: se recalcula su giro local
 * respecto al tronco ya suavizado.
 */

const TORSO: readonly Bone3D[] = ['hips', 'spine', 'chest', 'neck', 'head'];
/** Frecuencia de corte mínima (Hz) y cuánto sube con la velocidad de giro (Hz por rad/s). */
const MIN_CUTOFF = 1.2;
const BETA = 0.6;

const q = (value: Quat) => new Quaternion(value.x, value.y, value.z, value.w).normalize();
const plain = (value: Quaternion): Quat => ({ x: value.x, y: value.y, z: value.z, w: value.w });

function worldOf(frame: Motion3DFrame): Record<Bone3D, Quaternion> {
  const world = {} as Record<Bone3D, Quaternion>;
  for (const name of HUMANOID_BONES) {
    const parent = HUMANOID_PARENTS[name];
    world[name] = parent ? world[parent].clone().multiply(q(frame.rotations[name])) : q(frame.rotations[name]);
  }
  return world;
}

/** Una pasada del filtro sobre una secuencia de giros (en el orden dado). */
function pass(rotations: Quaternion[], times: number[]): Quaternion[] {
  const out: Quaternion[] = [];
  for (let i = 0; i < rotations.length; i++) {
    const current = rotations[i];
    if (i === 0) { out.push(current.clone()); continue; }
    const previous = out[i - 1];
    const dt = Math.abs(times[i] - times[i - 1]) / 1000;
    if (dt <= 0) { out.push(previous.clone()); continue; }
    const target = current.clone();
    if (previous.dot(target) < 0) target.set(-target.x, -target.y, -target.z, -target.w);
    const speed = previous.angleTo(target) / dt;
    const tau = 1 / (2 * Math.PI * (MIN_CUTOFF + BETA * speed));
    out.push(previous.clone().slerp(target, dt / (dt + tau)).normalize());
  }
  return out;
}

/** Devuelve fotogramas nuevos con el tronco suavizado (los no válidos no se tocan y cortan el filtro). */
export function smoothMotion3D(frames: readonly Motion3DFrame[]): Motion3DFrame[] {
  const result = frames.map(frame => ({ ...frame, rotations: { ...frame.rotations } }));
  const worlds = frames.map(worldOf);
  // Tramos seguidos de fotogramas válidos.
  let start = 0;
  while (start < frames.length) {
    if (!frames[start].valid) { start++; continue; }
    let end = start;
    while (end + 1 < frames.length && frames[end + 1].valid) end++;
    smoothRange(frames, worlds, result, start, end);
    start = end + 1;
  }
  return result;
}

function smoothRange(frames: readonly Motion3DFrame[], worlds: Record<Bone3D, Quaternion>[],
  result: Motion3DFrame[], start: number, end: number): void {
  if (end - start < 2) return;
  const times = frames.slice(start, end + 1).map(frame => frame.timestampMs);
  const smoothed = {} as Record<Bone3D, Quaternion[]>;
  for (const name of TORSO) {
    const raw = worlds.slice(start, end + 1).map(world => world[name]);
    const forward = pass(raw, times);
    smoothed[name] = pass(forward.slice().reverse(), times.slice().reverse()).reverse();
  }
  for (let i = start; i <= end; i++) {
    const world = { ...worlds[i] };
    for (const name of TORSO) world[name] = smoothed[name][i - start];
    const previous = i > start ? result[i - 1].rotations : undefined;
    for (const name of HUMANOID_BONES) {
      const parent = HUMANOID_PARENTS[name];
      const local = parent ? world[parent].clone().invert().multiply(world[name]).normalize() : world[name].clone();
      // Continuidad de signo, como en el solver.
      if (previous) {
        const p = previous[name];
        if (p.x * local.x + p.y * local.y + p.z * local.z + p.w * local.w < 0) local.set(-local.x, -local.y, -local.z, -local.w);
      }
      result[i].rotations[name] = plain(local);
    }
  }
}
