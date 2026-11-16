import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { schemaToDiagram, exportDiagram } from './schema-to-diagram.mjs';

export function schemaToPlantUml(schema) {
  return schemaToDiagram(schema, 'plantuml');
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  exportDiagram('plantuml').catch((error) => {
    console.error(error.message);
    process.exitCode = 1;
  });
}
