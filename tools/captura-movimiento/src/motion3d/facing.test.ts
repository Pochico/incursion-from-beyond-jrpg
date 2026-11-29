import assert from 'node:assert/strict';
import test from 'node:test';
import type { Landmark, LandmarkSet } from '../tracking/types.ts';
import { FacingTracker, mirrorBack } from './facing.ts';

/** Persona de pie en MediaPipe (x a la derecha de la imagen = izquierda de quien mira, y abajo, z hacia el fondo). */
function person(options: { back?: boolean; armOut?: number; face?: number } = {}): LandmarkSet {
  const world: Landmark[] = Array.from({ length: 33 }, () => ({ x: 0, y: 0, z: 0, visibility: 0.95 }));
  const set = (i: number, x: number, y: number, z = 0) => { world[i] = { x, y, z, visibility: 0.95 }; };
  set(0, 0, -0.62, -0.08);
  for (const s of [1, -1]) {
    const L = s === 1;
    set(L ? 11 : 12, s * 0.2, -0.45); set(L ? 13 : 14, s * (0.25 + (L ? options.armOut ?? 0 : 0)), -0.18, -0.05);
    set(L ? 15 : 16, s * 0.27, 0.05, -0.12); set(L ? 23 : 24, s * 0.1, 0); set(L ? 25 : 26, s * 0.11, 0.42, -0.03);
    set(L ? 27 : 28, s * 0.11, 0.83);
  }
  // De espaldas de verdad: la izquierda queda a la izquierda de la imagen y el pecho mira al fondo.
  const truth = options.back ? world.map(p => ({ ...p, x: -p.x, z: -p.z })) : world;
  const image = truth.map(p => ({ ...p, x: 0.5 + p.x * 0.5, y: 0.5 + p.y * 0.5 }));
  for (const i of [0, 2, 5]) image[i] = { ...image[i], visibility: options.face ?? (options.back ? 0.1 : 0.98) };
  return { pose: image, poseWorld: truth, face: [], leftHand: [], rightHand: [], blendshapes: {} };
}

/** Lo que suele dar MediaPipe de espaldas: el cuerpo leído como si mirase a la cámara. */
function asMediaPipeMisreads(set: LandmarkSet): LandmarkSet {
  return { ...set, poseWorld: mirrorBack(set.poseWorld), pose: mirrorBack(set.pose) };
}

test('de frente y bien etiquetado, no cambia nada', () => {
  const tracker = new FacingTracker();
  for (let i = 0; i < 10; i++) {
    const input = person();
    assert.equal(tracker.process(input), input);
  }
  assert.equal(tracker.flipped, false);
});

test('de espaldas leído como de frente: se corrige con la pista de la cara', () => {
  const tracker = new FacingTracker();
  const out = tracker.process(asMediaPipeMisreads(person({ back: true })));
  assert.equal(tracker.flipped, true);
  // El hombro izquierdo vuelve a la izquierda de la imagen.
  assert.ok(out.pose[11].x < out.pose[12].x);
});

test('un cambio de etiquetas en un fotograma suelto se deshace por continuidad', () => {
  const tracker = new FacingTracker();
  for (let i = 0; i < 5; i++) tracker.process(person({ armOut: 0.15, face: 0.5 }));
  const swapped = person({ armOut: 0.15, face: 0.5 });
  const flippedLabels = { ...swapped, poseWorld: mirrorBack(swapped.poseWorld), pose: mirrorBack(swapped.pose) };
  const out = tracker.process(flippedLabels);
  assert.ok(Math.abs(out.poseWorld[13].x - 0.4) < 1e-9, 'el codo izquierdo sigue donde estaba');
  assert.equal(tracker.flipped, true);
  tracker.process(person({ armOut: 0.15, face: 0.5 }));
  assert.equal(tracker.flipped, false);
});
