import { FilesetResolver, PoseLandmarker } from '@mediapipe/tasks-vision';
import type { PoseLandmarkerResult } from '@mediapipe/tasks-vision';
import { bodyConfidence, LandmarkSmoother } from '../motion/filters.ts';
import { FacingTracker } from '../motion3d/facing.ts';
import { MotionSolver } from '../motion/solver.ts';
import type { Landmark, LandmarkSet, MotionFrame, MotionWorkerRequest, MotionWorkerResponse } from '../tracking/types.ts';

// A small structural worker type avoids mixing DOM and WebWorker library globals.
const workerScope = self as unknown as {
  onmessage: ((event: MessageEvent<MotionWorkerRequest>) => void) | null;
  postMessage: (message: MotionWorkerResponse) => void;
};

// Modelo de pose «heavy» (solo cuerpo, el más preciso de MediaPipe): la
// herramienta solo usa el cuerpo, y el de Holistic es más flojo.
let landmarker: PoseLandmarker | null = null;
let facing = new FacingTracker();
let smoother = new LandmarkSmoother('balanced');
let lastTimestampMs = -Infinity;
let initializing = false;
let solver: MotionSolver | null = null;

function copyPoints(points: Landmark[] | undefined): Landmark[] {
  return (points ?? []).map(point => ({ ...point }));
}

function snapshot(result: PoseLandmarkerResult): LandmarkSet {
  return {
    pose: copyPoints(result.landmarks[0]),
    poseWorld: copyPoints(result.worldLandmarks[0]),
    face: [], leftHand: [], rightHand: [], blendshapes: {},
  };
}

async function createLandmarker(fileset: Awaited<ReturnType<typeof FilesetResolver.forVisionTasks>>, modelUrl: string,
  delegate: 'GPU' | 'CPU'): Promise<PoseLandmarker> {
  return PoseLandmarker.createFromOptions(fileset, {
    baseOptions: { modelAssetPath: modelUrl, delegate },
    canvas: new OffscreenCanvas(1, 1),
    runningMode: 'VIDEO',
    numPoses: 1,
    outputSegmentationMasks: false,
    minPoseDetectionConfidence: 0.5,
    minPosePresenceConfidence: 0.5,
    minTrackingConfidence: 0.5,
  });
}

async function initialize(message: Extract<MotionWorkerRequest, { type: 'initialize' }>): Promise<void> {
  if (initializing) throw new Error('The motion model is already initializing.');
  if (typeof OffscreenCanvas === 'undefined') {
    throw new Error('Este navegador no permite OffscreenCanvas en segundo plano. Actualízalo o prueba con Chrome o Safari recientes.');
  }
  initializing = true;
  try {
    landmarker?.close();
    landmarker = null;
    // Absolute runtime URLs keep Vite's dev import analysis from adding ?import
    // to public assets. BASE_URL also keeps the paths correct on a static subpath.
    const assetRoot = new URL(import.meta.env.BASE_URL, self.location.origin);
    const wasmRoot = new URL('mediapipe/wasm', assetRoot).href;
    const modelUrl = new URL('models/pose_landmarker_heavy.task', assetRoot).href;
    // tasks-vision 1.1.x ships an ES module WASM loader for module workers.
    const fileset = await FilesetResolver.forVisionTasks(wasmRoot, true);
    // La gráfica es mucho más rápida (sobre todo en el móvil); si el navegador
    // no la deja usar en segundo plano, se queda en la CPU.
    try {
      landmarker = await createLandmarker(fileset, modelUrl, 'GPU');
    } catch {
      landmarker = await createLandmarker(fileset, modelUrl, 'CPU');
    }
    smoother = new LandmarkSmoother(message.smoothing);
    facing = new FacingTracker();
    solver = null;
    lastTimestampMs = -Infinity;
    workerScope.postMessage({ type: 'ready', id: message.id });
  } finally {
    initializing = false;
  }
}

function processFrame(message: Extract<MotionWorkerRequest, { type: 'frame' }>): void {
  try {
    if (!landmarker || initializing) throw new Error('The motion model is not ready.');
    if (!Number.isFinite(message.timestampMs) || message.timestampMs < 0 || message.timestampMs <= lastTimestampMs) {
      throw new Error('Frame timestamps must be strictly increasing.');
    }
    lastTimestampMs = message.timestampMs;
    const startedAt = performance.now();
    const result = landmarker.detectForVideo(message.bitmap, message.timestampMs);
    const inferenceMs = performance.now() - startedAt;
    try {
      // Frente/espaldas e izquierda/derecha se corrigen antes de suavizar: si no,
      // un cambio de etiquetas se suaviza como un brazo que cruza el cuerpo.
      const raw = facing.process(snapshot(result));
      const frame: MotionFrame = {
        timestampMs: message.timestampMs,
        raw,
        cleaned: smoother.process(raw, message.timestampMs),
        confidence: bodyConfidence(raw.pose),
        inferenceMs,
      };
      solver ??= new MotionSolver({ width: message.bitmap.width, height: message.bitmap.height });
      frame.canonical = solver.process(frame);
      workerScope.postMessage({ type: 'frame', id: message.id, frame });
    } finally {
      for (const mask of result.segmentationMasks ?? []) mask.close();
    }
  } finally {
    message.bitmap.close();
  }
}

workerScope.onmessage = (event) => {
  const message = event.data;
  const operation = message.type === 'initialize'
    ? initialize(message)
    : Promise.resolve().then(() => processFrame(message));
  operation.catch((error: unknown) => {
    workerScope.postMessage({
      type: 'error',
      id: message.id,
      message: error instanceof Error ? error.message : String(error),
    });
  });
};
