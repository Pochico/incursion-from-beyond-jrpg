// Pintar zonas (Incursion From Beyond): con un pincel se marca qué parte del
// cuerpo es cada trozo de la malla (mano, antebrazo, pecho…). A partir de lo
// pintado se sacan los pesos de la piel (cada zona la mueve su hueso, con un
// degradado suave en las fronteras) y la posición de las articulaciones (el
// codo, en el centro de la frontera entre brazo y antebrazo). Así el rig sale
// de la forma del modelo y no hay que meter el esqueleto a mano.
import * as THREE from 'three';
import { HUMANOID_BONES, HUMANOID_PARENTS } from '../motion3d/types.ts';
import type { Bone3D } from '../motion3d/types.ts';
import type { AutoRigSource, JointName, Joints3D } from './autorig.ts';

/** Sin pintar. */
export const NO_ZONE = -1;
/** Las zonas son los huesos del cuerpo, en el orden de HUMANOID_BONES. */
export const ZONES: readonly Bone3D[] = HUMANOID_BONES;
export const ZONE_LABELS: Record<Bone3D, string> = {
  hips: 'Cadera', spine: 'Barriga', chest: 'Pecho', neck: 'Cuello', head: 'Cabeza',
  upperArmL: 'Brazo', forearmL: 'Antebrazo', handL: 'Mano',
  upperArmR: 'Brazo', forearmR: 'Antebrazo', handR: 'Mano',
  thighL: 'Muslo', shinL: 'Pierna', footL: 'Pie',
  thighR: 'Muslo', shinR: 'Pierna', footR: 'Pie',
};
/** Grupos para elegir zona en la interfaz. */
export const ZONE_GROUPS: { label: string; zones: Bone3D[] }[] = [
  { label: 'Cuerpo', zones: ['head', 'neck', 'chest', 'spine', 'hips'] },
  { label: 'Brazo izq.', zones: ['upperArmL', 'forearmL', 'handL'] },
  { label: 'Brazo der.', zones: ['upperArmR', 'forearmR', 'handR'] },
  { label: 'Pierna izq.', zones: ['thighL', 'shinL', 'footL'] },
  { label: 'Pierna der.', zones: ['thighR', 'shinR', 'footR'] },
];
export const ZONE_COLORS: Record<Bone3D, string> = {
  hips: '#e0a04a', spine: '#d8c35a', chest: '#c6f432', neck: '#7fd8a6', head: '#58c7e8',
  upperArmL: '#9b5cf0', forearmL: '#c487ff', handL: '#f0a8ff',
  upperArmR: '#e2557a', forearmR: '#ff8a9e', handR: '#ffc2cc',
  thighL: '#3f7ee8', shinL: '#6fa3ff', footL: '#a9c8ff',
  thighR: '#2fb38f', shinR: '#5fd6b2', footR: '#a3f0d8',
};
export const UNPAINTED_COLOR = '#6d6a78';

export function zoneIndex(bone: Bone3D): number { return ZONES.indexOf(bone); }

/** La misma zona del otro lado (brazo izq. ↔ brazo der.); las del centro, igual. */
export function mirrorZone(zone: number): number {
  if (zone < 0) return zone;
  const name = ZONES[zone];
  const side = name.endsWith('L') ? 'L' : name.endsWith('R') ? 'R' : '';
  if (!side) return zone;
  return zoneIndex((name.slice(0, -1) + (side === 'L' ? 'R' : 'L')) as Bone3D);
}

// --- Capa de pintura -----------------------------------------------------------------

/** Zona de cada vértice, una capa por parte de la fuente (se crea vacía). */
export function ensurePaint(source: AutoRigSource): Int8Array[] {
  if (!source.paint || source.paint.length !== source.parts.length) {
    source.paint = source.parts.map(part => new Int8Array(part.geometry.getAttribute('position').count).fill(NO_ZONE));
  }
  return source.paint;
}

export function hasPaint(source: AutoRigSource): boolean {
  return !!source.paint?.some(layer => layer.some(zone => zone !== NO_ZONE));
}

export function clearPaint(source: AutoRigSource): void {
  for (const layer of ensurePaint(source)) layer.fill(NO_ZONE);
}

// --- Topología: vértices soldados y vecinos ------------------------------------------

/**
 * Un modelo de glTF suele tener vértices repetidos en las costuras de la textura.
 * Se sueldan por posición (`group`) y se guardan los vecinos de cada grupo en CSR.
 */
export interface Topology {
  group: Int32Array;      // vértice → grupo soldado
  members: Int32Array[];  // grupo → vértices
  start: Int32Array;      // vecinos del grupo g: neighbors[start[g] .. start[g + 1])
  neighbors: Int32Array;
  position: Float32Array; // posición de cada grupo (x, y, z)
}

const topologies = new WeakMap<THREE.BufferGeometry, Topology>();

export function topologyOf(geometry: THREE.BufferGeometry): Topology {
  const cached = topologies.get(geometry);
  if (cached) return cached;
  const position = geometry.getAttribute('position');
  const count = position.count;
  const group = new Int32Array(count);
  const keys = new Map<string, number>();
  const positions: number[] = [];
  const q = (value: number) => Math.round(value * 1e5);
  for (let i = 0; i < count; i++) {
    const x = position.getX(i), y = position.getY(i), z = position.getZ(i);
    const key = `${q(x)},${q(y)},${q(z)}`;
    let id = keys.get(key);
    if (id === undefined) { id = keys.size; keys.set(key, id); positions.push(x, y, z); }
    group[i] = id;
  }
  const groups = keys.size;
  const members: number[][] = Array.from({ length: groups }, () => []);
  for (let i = 0; i < count; i++) members[group[i]].push(i);
  // Aristas de los triángulos (sin índice: cada tres vértices seguidos).
  const sets: Set<number>[] = Array.from({ length: groups }, () => new Set<number>());
  const index = geometry.index;
  const triangles = index ? index.count / 3 : count / 3;
  const vertexAt = (t: number) => index ? index.getX(t) : t;
  for (let t = 0; t < triangles; t++) {
    const a = group[vertexAt(t * 3)], b = group[vertexAt(t * 3 + 1)], c = group[vertexAt(t * 3 + 2)];
    if (a !== b) { sets[a].add(b); sets[b].add(a); }
    if (b !== c) { sets[b].add(c); sets[c].add(b); }
    if (a !== c) { sets[a].add(c); sets[c].add(a); }
  }
  const start = new Int32Array(groups + 1);
  for (let g = 0; g < groups; g++) start[g + 1] = start[g] + sets[g].size;
  const neighbors = new Int32Array(start[groups]);
  for (let g = 0; g < groups; g++) neighbors.set([...sets[g]], start[g]);
  const topology: Topology = { group, members: members.map(list => Int32Array.from(list)), start, neighbors, position: Float32Array.from(positions) };
  topologies.set(geometry, topology);
  return topology;
}

// --- Pincel ---------------------------------------------------------------------------

/**
 * Pinta `zone` en los vértices de la parte `part` que están a menos de `radius` de
 * `center` y conectados por la malla con el vértice más cercano al centro (así no
 * se cuela en otra pieza que esté cerca, como el costado cuando pintas el brazo).
 * Devuelve los vértices que han cambiado.
 */
export function paintStroke(source: AutoRigSource, part: number, center: THREE.Vector3, radius: number, zone: number): number[] {
  const layer = ensurePaint(source)[part];
  const topology = topologyOf(source.parts[part].geometry);
  const p = topology.position;
  const groups = topology.members.length;
  const distanceSq = (g: number) => {
    const dx = p[g * 3] - center.x, dy = p[g * 3 + 1] - center.y, dz = p[g * 3 + 2] - center.z;
    return dx * dx + dy * dy + dz * dz;
  };
  let seed = -1, best = Infinity;
  for (let g = 0; g < groups; g++) { const d = distanceSq(g); if (d < best) { best = d; seed = g; } }
  const r2 = radius * radius;
  if (seed < 0 || best > r2) return [];
  const changed: number[] = [];
  const seen = new Uint8Array(groups);
  const queue = [seed]; seen[seed] = 1;
  while (queue.length) {
    const g = queue.pop()!;
    for (const v of topology.members[g]) if (layer[v] !== zone) { layer[v] = zone; changed.push(v); }
    for (let k = topology.start[g]; k < topology.start[g + 1]; k++) {
      const n = topology.neighbors[k];
      if (!seen[n] && distanceSq(n) <= r2) { seen[n] = 1; queue.push(n); }
    }
  }
  return changed;
}

/** Parte y punto de la malla más cercanos a `point` (para la simetría: el punto del otro lado). */
export function nearestSurface(source: AutoRigSource, point: THREE.Vector3): { part: number; point: THREE.Vector3; distance: number } | undefined {
  let found: { part: number; point: THREE.Vector3; distance: number } | undefined;
  source.parts.forEach((part, index) => {
    const p = topologyOf(part.geometry).position;
    for (let g = 0; g < p.length / 3; g++) {
      const d = Math.hypot(p[g * 3] - point.x, p[g * 3 + 1] - point.y, p[g * 3 + 2] - point.z);
      if (!found || d < found.distance) found = { part: index, point: new THREE.Vector3(p[g * 3], p[g * 3 + 1], p[g * 3 + 2]), distance: d };
    }
  });
  return found;
}

// --- Zonas completas: lo sin pintar toma la zona pintada más cercana por la malla -------

/**
 * Zona de cada grupo soldado. Lo pintado manda; lo demás toma la zona pintada más
 * cercana caminando por la malla (no en línea recta). Lo que no llega a nada
 * pintado (una pieza suelta sin pintar) queda en NO_ZONE.
 */
export function groupZones(geometry: THREE.BufferGeometry, layer: Int8Array): Int8Array {
  const topology = topologyOf(geometry);
  const groups = topology.members.length;
  const zones = new Int8Array(groups).fill(NO_ZONE);
  const distance = new Float32Array(groups).fill(Infinity);
  // Dijkstra sencillo con cola ordenada por cubos: las mallas tienen miles de vértices.
  const frontier: number[] = [];
  for (let g = 0; g < groups; g++) {
    for (const v of topology.members[g]) if (layer[v] !== NO_ZONE) { zones[g] = layer[v]; break; }
    if (zones[g] !== NO_ZONE) { distance[g] = 0; frontier.push(g); }
  }
  const p = topology.position;
  const edge = (a: number, b: number) => Math.hypot(p[a * 3] - p[b * 3], p[a * 3 + 1] - p[b * 3 + 1], p[a * 3 + 2] - p[b * 3 + 2]);
  // Varias pasadas de relajación (Bellman-Ford por frentes): suficiente y sin montículo.
  let current = frontier;
  while (current.length) {
    const next: number[] = [];
    for (const g of current) {
      for (let k = topology.start[g]; k < topology.start[g + 1]; k++) {
        const n = topology.neighbors[k];
        const d = distance[g] + edge(g, n);
        if (d < distance[n] - 1e-9 && !(distance[n] === 0)) { distance[n] = d; zones[n] = zones[g]; next.push(n); }
      }
    }
    current = next;
  }
  return zones;
}

// --- Pesos ----------------------------------------------------------------------------

/**
 * Pesos de la piel desde la pintura: cada zona, entera para su hueso; en las
 * fronteras se mezclan con un degradado (`smoothing` pasadas de promedio con los
 * vecinos). Lo que no tiene zona usa `fallback` (los pesos por distancia).
 */
export function paintedSkinWeights(geometry: THREE.BufferGeometry, layer: Int8Array,
  fallback: { indices: Uint16Array; weights: Float32Array }, smoothing = 6): { indices: Uint16Array; weights: Float32Array } {
  const topology = topologyOf(geometry);
  const groups = topology.members.length;
  const zones = groupZones(geometry, layer);
  const Z = ZONES.length;
  let w = new Float32Array(groups * Z);
  for (let g = 0; g < groups; g++) if (zones[g] !== NO_ZONE) w[g * Z + zones[g]] = 1;
  // Degradado en las fronteras: promedio con los vecinos (solo entre grupos con zona).
  for (let pass = 0; pass < smoothing; pass++) {
    const next = new Float32Array(w.length);
    for (let g = 0; g < groups; g++) {
      if (zones[g] === NO_ZONE) continue;
      let count = 1;
      for (let z = 0; z < Z; z++) next[g * Z + z] = w[g * Z + z];
      for (let k = topology.start[g]; k < topology.start[g + 1]; k++) {
        const n = topology.neighbors[k];
        if (zones[n] === NO_ZONE) continue;
        count++;
        for (let z = 0; z < Z; z++) next[g * Z + z] += w[n * Z + z];
      }
      for (let z = 0; z < Z; z++) next[g * Z + z] /= count;
    }
    w = next;
  }
  const count = topology.group.length;
  const indices = new Uint16Array(count * 4), weights = new Float32Array(count * 4);
  const order = new Array<number>(Z);
  for (let v = 0; v < count; v++) {
    const g = topology.group[v];
    if (zones[g] === NO_ZONE) {
      indices.set(fallback.indices.subarray(v * 4, v * 4 + 4), v * 4);
      weights.set(fallback.weights.subarray(v * 4, v * 4 + 4), v * 4);
      continue;
    }
    for (let z = 0; z < Z; z++) order[z] = z;
    order.sort((a, b) => w[g * Z + b] - w[g * Z + a]);
    let sum = 0;
    for (let slot = 0; slot < 4; slot++) sum += w[g * Z + order[slot]];
    for (let slot = 0; slot < 4; slot++) {
      indices[v * 4 + slot] = order[slot];
      weights[v * 4 + slot] = sum > 0 ? w[g * Z + order[slot]] / sum : slot === 0 ? 1 : 0;
    }
  }
  return { indices, weights };
}

// --- Articulaciones desde la pintura --------------------------------------------------

/** Punta de cada hueso final (para la longitud de cabeza, manos y pies). */
const TIPS: Partial<Record<Bone3D, JointName>> = { head: 'headTop', handL: 'handTipL', handR: 'handTipR', footL: 'toeL', footR: 'toeR' };

/**
 * Coloca las articulaciones según las zonas: cada una en el centro de la frontera
 * con la zona de su padre (el codo, entre brazo y antebrazo; el hombro, entre
 * brazo y pecho), y las puntas en el punto de la zona más alejado de su
 * articulación. Lo que no se puede sacar (zonas sin pintar o que no se tocan) se
 * queda como estaba en `current`. Devuelve las articulaciones nuevas y cuáles ha movido.
 */
export function jointsFromPaint(source: AutoRigSource, current: Joints3D): { joints: Joints3D; moved: JointName[] } {
  const sums = new Map<string, { x: number; y: number; z: number; n: number }>();
  const add = (key: string, p: Float32Array, g: number) => {
    const s = sums.get(key) ?? { x: 0, y: 0, z: 0, n: 0 };
    s.x += p[g * 3]; s.y += p[g * 3 + 1]; s.z += p[g * 3 + 2]; s.n++;
    sums.set(key, s);
  };
  const zoneGroups: { p: Float32Array; groups: number[] }[][] = ZONES.map(() => []);
  const paint = ensurePaint(source);
  source.parts.forEach((part, index) => {
    const topology = topologyOf(part.geometry);
    const zones = groupZones(part.geometry, paint[index]);
    const p = topology.position;
    const byZone = new Map<number, number[]>();
    for (let g = 0; g < zones.length; g++) {
      const z = zones[g];
      if (z === NO_ZONE) continue;
      if (!byZone.has(z)) byZone.set(z, []);
      byZone.get(z)!.push(g);
      // Frontera: grupo de una zona con un vecino de la zona de su padre (o al revés).
      for (let k = topology.start[g]; k < topology.start[g + 1]; k++) {
        const nz = zones[topology.neighbors[k]];
        if (nz === NO_ZONE || nz === z) continue;
        if (HUMANOID_PARENTS[ZONES[z]] === ZONES[nz]) { add(ZONES[z], p, g); break; }
        if (HUMANOID_PARENTS[ZONES[nz]] === ZONES[z]) { add(ZONES[nz], p, g); break; }
      }
    }
    for (const [z, list] of byZone) zoneGroups[z].push({ p, groups: list });
  });
  const joints = Object.fromEntries(Object.entries(current).map(([name, value]) => [name, value.clone()])) as Joints3D;
  const moved: JointName[] = [];
  for (const bone of ZONES) {
    const s = sums.get(bone);
    if (!s || s.n < 3) continue;
    joints[bone].set(s.x / s.n, s.y / s.n, s.z / s.n);
    moved.push(bone);
  }
  // Las puntas: lo más lejano de la zona desde su articulación.
  for (const [bone, tip] of Object.entries(TIPS) as [Bone3D, JointName][]) {
    const from = joints[bone];
    let best: THREE.Vector3 | undefined, bestDistance = 0;
    for (const { p, groups } of zoneGroups[zoneIndex(bone)]) {
      for (const g of groups) {
        const d = (p[g * 3] - from.x) ** 2 + (p[g * 3 + 1] - from.y) ** 2 + (p[g * 3 + 2] - from.z) ** 2;
        if (d > bestDistance) { bestDistance = d; best = new THREE.Vector3(p[g * 3], p[g * 3 + 1], p[g * 3 + 2]); }
      }
    }
    if (best) {
      // La coronilla, en el eje; las puntas de manos y pies, tal cual.
      if (tip === 'headTop') best.set(from.x, best.y, from.z);
      joints[tip].copy(best);
      moved.push(tip);
    }
  }
  // La cadera, entre las dos ingles si se han sacado de la pintura.
  if (moved.includes('thighL') && moved.includes('thighR')) {
    joints.hips.set((joints.thighL.x + joints.thighR.x) / 2, Math.max(joints.thighL.y, joints.thighR.y) + .03, (joints.thighL.z + joints.thighR.z) / 2);
    moved.push('hips');
  }
  return { joints, moved };
}
