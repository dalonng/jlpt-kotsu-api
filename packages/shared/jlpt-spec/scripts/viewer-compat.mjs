import { createRequire } from 'node:module';

// Viewer 0.88.0's bundled renderer requires React through a CommonJS external.
// Expose a resolver rooted at the viewer package for this compiler process only.
globalThis.require ??= createRequire(import.meta.resolve('@typespec/html-program-viewer'));
