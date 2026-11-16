import assert from 'node:assert/strict';
import test from 'node:test';
import { schemaToPlantUml } from './schema-to-plantuml.mjs';

test('exports PlantUML declarations, inheritance, nullable references and tuple positions', () => {
  const diagram = schemaToPlantUml({
    type: 'object',
    properties: {
      sections: { type: 'array', prefixItems: [{ $ref: '#/$defs/Reading' }] },
      passage: { anyOf: [{ $ref: '#/$defs/Passage' }, { type: 'null' }] },
    },
    required: ['sections', 'passage'],
    $defs: {
      Base: { type: 'object' },
      Reading: { type: 'object', allOf: [{ $ref: '#/$defs/Base' }], properties: {
        questions: { type: 'array', minItems: 1, items: { $ref: '#/$defs/Question' } },
      }, required: ['questions'] },
      Question: { type: 'object' },
      Passage: { type: 'object' },
      Status: { type: 'string', enum: ['pending', 'verified'] },
      Seconds: { type: 'number', minimum: 0 },
    },
  });
  assert.match(diagram, /^@startuml\n/);
  assert.match(diagram, /\n@enduml\n$/);
  assert.match(diagram, /enum Status \{\n        pending\n        verified/);
  assert.match(diagram, /class Seconds <<scalar>>/);
  assert.match(diagram, /\+value : number/);
  assert.match(diagram, /\+passage : Nullable<Passage>/);
  assert.match(diagram, /Exam "1" --> "0\.\.1" Passage : passage/);
  assert.match(diagram, /Exam "1" --> "1" Reading : sections_1/);
  assert.match(diagram, /Base <\|-- Reading/);
  assert.match(diagram, /Reading "1" --> "1\.\.\*" Question : questions/);
  assert.doesNotMatch(diagram, /classDiagram|Nullable~/);
});

test('PlantUML exporter rejects broken local references', () => {
  assert.throws(() => schemaToPlantUml({ type: 'object', properties: {
    source: { $ref: '#/$defs/Missing' },
  } }), /Missing schema definition/);
});
