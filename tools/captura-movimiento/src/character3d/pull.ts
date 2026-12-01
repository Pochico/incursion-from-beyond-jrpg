// Tirar de una parte (Incursion From Beyond): arrastras la mano y se mueve el
// codo, que tira del hombro, que tira un poco del pecho… La fuerza se va
// perdiendo hacia el centro del cuerpo. Los hijos siguen a su padre por la
// jerarquía: el codo mueve la mano. Sirve para probar el rig (pesos y
// articulaciones) sin necesidad de una captura.
import * as THREE from 'three';

export interface PullOptions {
  /** Fuerza que conserva cada eslabón respecto al anterior (1 = todos igual). */
  falloff?: number;
  /** Cuántos huesos hacia el centro se mueven como mucho. */
  depth?: number;
  /** Pasadas del ajuste (más = llega mejor al objetivo). */
  iterations?: number;
}

export const PULL_DEFAULTS: Required<PullOptions> = { falloff: .55, depth: 4, iterations: 10 };

/**
 * Huesos que se mueven al tirar de `handle`, del más cercano al más lejano, con
 * su fuerza: el padre de `handle` gira con fuerza 1, el abuelo con `falloff`, el
 * siguiente con `falloff²`… La raíz (la cadera, sin un hueso por encima) no gira:
 * el cuerpo no sale volando.
 */
export function pullChain(handle: THREE.Object3D, options: PullOptions = {}): { bone: THREE.Bone; strength: number }[] {
  const { falloff, depth } = { ...PULL_DEFAULTS, ...options };
  const chain: { bone: THREE.Bone; strength: number }[] = [];
  let bone = handle.parent;
  let strength = 1;
  while (bone && (bone as THREE.Bone).isBone && (bone.parent as THREE.Bone | null)?.isBone && chain.length < depth) {
    chain.push({ bone: bone as THREE.Bone, strength });
    strength *= falloff;
    bone = bone.parent;
  }
  return chain;
}

const _effector = new THREE.Vector3(), _pivot = new THREE.Vector3(), _toEffector = new THREE.Vector3(), _toTarget = new THREE.Vector3();
const _q = new THREE.Quaternion(), _parent = new THREE.Quaternion(), _parentInverse = new THREE.Quaternion(), _identity = new THREE.Quaternion();

/**
 * Gira la cadena para acercar `handle` a `target` (en coordenadas del mundo).
 * Cada hueso gira solo una parte de lo que haría falta, según su fuerza: los
 * cercanos a la mano hacen casi todo y los del centro apenas acompañan.
 * Devuelve la distancia que queda al objetivo.
 */
export function pullTowards(handle: THREE.Object3D, target: THREE.Vector3, options: PullOptions = {}): number {
  const settings = { ...PULL_DEFAULTS, ...options };
  const chain = pullChain(handle, settings);
  for (let pass = 0; pass < settings.iterations; pass++) {
    for (const { bone, strength } of chain) {
      handle.getWorldPosition(_effector);
      bone.getWorldPosition(_pivot);
      _toEffector.subVectors(_effector, _pivot);
      _toTarget.subVectors(target, _pivot);
      if (_toEffector.lengthSq() < 1e-10 || _toTarget.lengthSq() < 1e-10) continue;
      _q.setFromUnitVectors(_toEffector.normalize(), _toTarget.normalize());
      // Solo una parte del giro, y menos en cada pasada para que el centro no acabe haciéndolo todo.
      _q.slerp(_identity, 1 - strength / (1 + pass * (1 - strength)));
      // Giro en el mundo → giro local: L' = P⁻¹ · q · P · L.
      (bone.parent ?? bone).getWorldQuaternion(_parent);
      _parentInverse.copy(_parent).invert();
      bone.quaternion.premultiply(_parentInverse.multiply(_q).multiply(_parent)).normalize();
      bone.updateMatrixWorld(true);
    }
  }
  handle.getWorldPosition(_effector);
  return _effector.distanceTo(target);
}
