import assert from 'node:assert/strict';
import test from 'node:test';
import { schemaToMermaid } from './schema-to-mermaid.mjs';

test('preserves tuple positions, inherited models and nullable references', () => {
  const diagram = schemaToMermaid({
    type: 'object',
    properties: { sections: { type: 'array', prefixItems: [{ $ref: '#/$defs/Reading' }] } },
    required: ['sections'],
    $defs: {
      Base: { type: 'object', properties: { status: { $ref: '#/$defs/Status' } }, required: ['status'] },
      Reading: { type: 'object', allOf: [{ $ref: '#/$defs/Base' }], properties: {
        passage: { anyOf: [{ $ref: '#/$defs/Passage' }, { type: 'null' }] },
        questions: { type: 'array', items: { $ref: '#/$defs/Question' } },
      } },
      Passage: { type: 'object' },
      Question: { type: 'object' },
      Status: { type: 'string', enum: ['pending', 'verified'] },
    },
  });
  assert.match(diagram, /Exam "1" --> "1" Reading : sections_1/);
  assert.match(diagram, /Base <\|-- Reading/);
  assert.match(diagram, /Nullable~Passage~ passage\?/);
  assert.match(diagram, /Reading "1" --> "0\.\.1" Passage : passage/);
  assert.match(diagram, /Reading "1" --> "0\.\.\*" Question : questions/);
  assert.match(diagram, /<<enumeration>>\n        pending\n        verified/);
});

test('preserves nonempty collection bounds', () => {
  const diagram = schemaToMermaid({
    type: 'object',
    properties: { choices: { type: 'array', minItems: 1, items: { $ref: '#/$defs/Choice' } } },
    required: ['choices'],
    $defs: { Choice: { type: 'object' } },
  });
  assert.match(diagram, /Exam "1" --> "1\.\.\*" Choice : choices/);
});

test('rejects unresolved references rather than generating broken relations', () => {
  assert.throws(() => schemaToMermaid({ type: 'object', properties: {
    source: { $ref: '#/$defs/Missing' },
  } }), /Missing schema definition/);
});

test('rejects identifier collisions after sanitizing schema names', () => {
  assert.throws(() => schemaToMermaid({ $defs: { 'A-B': {}, A_B: {} } }), /Ambiguous diagram identifier/);
});
