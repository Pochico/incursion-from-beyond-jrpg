import test from 'node:test';
import assert from 'node:assert/strict';
import * as THREE from 'three';
import { captureAutoRigSource, estimateJoints, autoPaint, buildAutoRigObject } from './autorig.ts';
import type { AutoRigSource } from './autorig.ts';
import { NO_ZONE, ensurePaint, groupZones, hasPaint, jointsFromPaint, mirrorZone, paintStroke, paintedSkinWeights, topologyOf, zoneIndex } from './paint.ts';

/** Un brazo: cilindro a lo largo de +X, de x=0,2 (hombro) a x=0,9 (punta de la mano), a la altura del pecho. */
function armSource(): AutoRigSource {
  const geometry = new THREE.CylinderGeometry(.04, .04, .7, 12, 28);
  geometry.rotateZ(-Math.PI / 2);
  geometry.translate(.55, 1.42, 0);
  return { name: 'brazo', parts: [{ geometry, material: new THREE.MeshBasicMaterial(), name: 'brazo' }], facing: 0 };
}

/** Pinta el brazo en tres tramos: brazo, antebrazo y mano. */
function paintArm(source: AutoRigSource): void {
  const layer = ensurePaint(source)[0];
  const position = source.parts[0].geometry.getAttribute('position');
  for (let v = 0; v < layer.length; v++) {
    const x = position.getX(v);
    layer[v] = zoneIndex(x < .45 ? 'upperArmL' : x < .75 ? 'forearmL' : 'handL');
  }
}

test('la topología suelda la costura del cilindro', () => {
  const source = armSource();
  const topology = topologyOf(source.parts[0].geometry);
  assert.ok(topology.members.length < source.parts[0].geometry.getAttribute('position').count, 'hay vértices repetidos soldados');
  for (let g = 0; g < topology.members.length; g++) assert.ok(topology.start[g + 1] > topology.start[g], 'todos tienen vecinos');
});

test('el pincel pinta lo conectado dentro del radio', () => {
  const source = armSource();
  const changed = paintStroke(source, 0, new THREE.Vector3(.85, 1.42, .04), .08, zoneIndex('handL'));
  assert.ok(changed.length > 10);
  const position = source.parts[0].geometry.getAttribute('position');
  for (const v of changed) assert.ok(Math.abs(position.getX(v) - .85) <= .09);
  assert.ok(hasPaint(source));
});

test('lo sin pintar toma la zona más cercana por la malla', () => {
  const source = armSource();
  const layer = ensurePaint(source)[0];
  const position = source.parts[0].geometry.getAttribute('position');
  for (let v = 0; v < layer.length; v++) { const x = position.getX(v); if (x < .25) layer[v] = zoneIndex('upperArmL'); if (x > .85) layer[v] = zoneIndex('handL'); }
  const zones = groupZones(source.parts[0].geometry, layer);
  const p = topologyOf(source.parts[0].geometry).position;
  for (let g = 0; g < zones.length; g++) {
    assert.notEqual(zones[g], NO_ZONE);
    const x = p[g * 3];
    if (x < .5) assert.equal(zones[g], zoneIndex('upperArmL'));
    if (x > .6) assert.equal(zones[g], zoneIndex('handL'));
  }
});

test('pesos: enteros dentro de cada zona y degradados en la frontera', () => {
  const source = armSource();
  paintArm(source);
  const geometry = source.parts[0].geometry;
  const count = geometry.getAttribute('position').count;
  const fallback = { indices: new Uint16Array(count * 4), weights: new Float32Array(count * 4) };
  const { indices, weights } = paintedSkinWeights(geometry, ensurePaint(source)[0], fallback, 4);
  const position = geometry.getAttribute('position');
  const weightOf = (v: number, zone: number) => { let w = 0; for (let s = 0; s < 4; s++) if (indices[v * 4 + s] === zone) w += weights[v * 4 + s]; return w; };
  let blended = 0;
  for (let v = 0; v < count; v++) {
    const sum = weights[v * 4] + weights[v * 4 + 1] + weights[v * 4 + 2] + weights[v * 4 + 3];
    assert.ok(Math.abs(sum - 1) < 1e-4);
    const x = position.getX(v);
    if (x > .85) assert.ok(weightOf(v, zoneIndex('handL')) > .99, 'la punta de la mano es toda de la mano');
    if (x < .3) assert.ok(weightOf(v, zoneIndex('upperArmL')) > .99);
    if (Math.abs(x - .45) < .02 && weightOf(v, zoneIndex('upperArmL')) > .1 && weightOf(v, zoneIndex('forearmL')) > .1) blended++;
  }
  assert.ok(blended > 0, 'en el codo se mezclan brazo y antebrazo');
});

test('las articulaciones salen de las fronteras entre zonas', () => {
  const source = armSource();
  paintArm(source);
  const muneco = estimateJoints(captureAutoRigSource(new THREE.Mesh(new THREE.BoxGeometry(.4, 1.85, .2).translate(0, .925, 0)), 'caja'));
  const { joints, moved } = jointsFromPaint(source, muneco);
  assert.ok(moved.includes('forearmL') && moved.includes('handL') && moved.includes('handTipL'));
  assert.ok(Math.abs(joints.forearmL.x - .45) < .03, `codo en ${joints.forearmL.x}`);
  assert.ok(Math.abs(joints.forearmL.y - 1.42) < .01 && Math.abs(joints.forearmL.z) < .01, 'el codo queda en el centro del brazo, no en la piel');
  assert.ok(Math.abs(joints.handL.x - .75) < .03);
  assert.ok(joints.handTipL.x > .88, 'la punta de la mano, en el extremo');
  assert.ok(!moved.includes('upperArmL'), 'sin pecho pintado, el hombro no se toca');
});

test('rellenar automático pinta todo y el rig usa esos pesos', () => {
  const root = new THREE.Group();
  root.add(new THREE.Mesh(new THREE.BoxGeometry(.36, 1.85, .2, 2, 12, 2).translate(0, .925, 0)));
  const source = captureAutoRigSource(root, 'caja');
  const joints = estimateJoints(source);
  autoPaint(source, joints);
  assert.ok(ensurePaint(source)[0].every(z => z !== NO_ZONE));
  const { root: rigged } = buildAutoRigObject(source, joints);
  const mesh = rigged.children.find(child => (child as THREE.SkinnedMesh).isSkinnedMesh) as THREE.SkinnedMesh;
  const w = mesh.geometry.getAttribute('skinWeight');
  for (let v = 0; v < w.count; v++) assert.ok(Math.abs(w.getX(v) + w.getY(v) + w.getZ(v) + w.getW(v) - 1) < 1e-4);
});

test('simetría de zonas', () => {
  assert.equal(mirrorZone(zoneIndex('handL')), zoneIndex('handR'));
  assert.equal(mirrorZone(zoneIndex('chest')), zoneIndex('chest'));
  assert.equal(mirrorZone(NO_ZONE), NO_ZONE);
});
