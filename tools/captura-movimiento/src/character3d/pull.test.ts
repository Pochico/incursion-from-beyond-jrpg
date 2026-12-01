import test from 'node:test';
import assert from 'node:assert/strict';
import * as THREE from 'three';
import { pullChain, pullTowards } from './pull.ts';

/** Cadera → pecho → brazo → antebrazo → mano, en horizontal hacia +X. */
function arm() {
  const root = new THREE.Group();
  const make = (name: string, x: number, y: number, parent: THREE.Object3D) => { const b = new THREE.Bone(); b.name = name; b.position.set(x, y, 0); parent.add(b); return b; };
  const hips = make('hips', 0, 1, root);
  const chest = make('chest', 0, .4, hips);
  const upper = make('upperArm', .2, 0, chest);
  const fore = make('forearm', .3, 0, upper);
  const hand = make('hand', .3, 0, fore);
  root.updateMatrixWorld(true);
  return { root, hips, chest, upper, fore, hand };
}

const angle = (bone: THREE.Bone) => 2 * Math.acos(Math.min(1, Math.abs(bone.quaternion.w)));

test('la cadena va de la mano hacia el centro, sin la raíz, perdiendo fuerza', () => {
  const { hand, fore, upper, chest } = arm();
  const chain = pullChain(hand);
  assert.deepEqual(chain.map(link => link.bone), [fore, upper, chest]);
  assert.ok(chain[0].strength > chain[1].strength && chain[1].strength > chain[2].strength);
});

test('tirar de la mano la acerca al objetivo y el codo gira más que el hombro y el pecho', () => {
  const { hand, fore, upper, chest } = arm();
  const target = new THREE.Vector3(.6, 1.75, .1);
  const before = hand.getWorldPosition(new THREE.Vector3()).distanceTo(target);
  const left = pullTowards(hand, target);
  assert.ok(left < before * .3, `queda ${left} de ${before}`);
  assert.ok(angle(fore) > angle(upper), 'el codo gira más que el hombro');
  assert.ok(angle(upper) >= angle(chest), 'el hombro, más que el pecho');
  assert.ok(angle(chest) < .2, 'el pecho apenas acompaña');
});

test('los hijos siguen al padre: girar el codo mueve la mano', () => {
  const { hand, fore } = arm();
  const before = hand.getWorldPosition(new THREE.Vector3());
  fore.rotation.z = Math.PI / 2; fore.updateMatrixWorld(true);
  assert.ok(hand.getWorldPosition(new THREE.Vector3()).distanceTo(before) > .2);
});
