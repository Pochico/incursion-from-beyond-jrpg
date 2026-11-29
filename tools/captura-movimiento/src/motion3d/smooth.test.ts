import assert from 'node:assert/strict';
import test from 'node:test';
import { Quaternion, Vector3 } from 'three';
import { createDemo3D } from './demo.ts';
import { smoothMotion3D } from './smooth.ts';
import { HUMANOID_BONES, HUMANOID_PARENTS } from './types.ts';
import type { Bone3D, Motion3DFrame } from './types.ts';

const world = (frame: Motion3DFrame) => {
  const out = {} as Record<Bone3D, Quaternion>;
  for (const name of HUMANOID_BONES) {
    const r = frame.rotations[name], parent = HUMANOID_PARENTS[name];
    const local = new Quaternion(r.x, r.y, r.z, r.w);
    out[name] = parent ? out[parent].clone().multiply(local) : local;
  }
  return out;
};

test('quita el temblor del tronco y conserva la dirección de brazos y piernas', () => {
  const frames = createDemo3D().motionFrames;
  let seed = 7;
  const noise = () => ((seed = (seed * 16807) % 2147483647) / 2147483647 - 0.5) * 0.25;
  const noisy = frames.map(frame => {
    const jitter = new Quaternion().setFromAxisAngle(new Vector3(0, 1, 0), noise());
    const h = frame.rotations.hips;
    const hips = jitter.multiply(new Quaternion(h.x, h.y, h.z, h.w));
    return { ...frame, rotations: { ...frame.rotations, hips: { x: hips.x, y: hips.y, z: hips.z, w: hips.w } } };
  });
  const smoothed = smoothMotion3D(noisy);
  const roughness = (list: Motion3DFrame[]) => list.slice(1).reduce((sum, frame, i) =>
    sum + world(frame).hips.angleTo(world(list[i]).hips), 0);
  assert.ok(roughness(smoothed) < roughness(noisy) * 0.6, `${roughness(smoothed)} vs ${roughness(noisy)}`);
  for (let i = 0; i < noisy.length; i += 17) {
    const before = world(noisy[i]), after = world(smoothed[i]);
    for (const name of ['forearmL', 'shinR'] as Bone3D[]) assert.ok(before[name].angleTo(after[name]) < 1e-6, name);
  }
});

test('los fotogramas no válidos no se tocan', () => {
  const frames = createDemo3D().motionFrames.map((frame, i) => i === 10 ? { ...frame, valid: false } : frame);
  const smoothed = smoothMotion3D(frames);
  assert.deepEqual(smoothed[10].rotations, frames[10].rotations);
});
