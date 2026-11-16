import assert from 'node:assert/strict';
import test, { after } from 'node:test';
import { readFile } from 'node:fs/promises';
import { JSDOM } from 'jsdom';
import { viewerDiagrams } from './viewer-diagrams.mjs';
import { schemaToMermaid } from './schema-to-mermaid.mjs';

// Mermaid's text sanitizer needs a DOM even for syntax-only parsing. These tests
// use its real parser; browser layout is checked separately in the local Viewer.
const dom = new JSDOM('<!doctype html><html><body></body></html>');
globalThis.window = dom.window;
globalThis.document = dom.window.document;
after(() => dom.window.close());
const { default: mermaid } = await import('mermaid');
mermaid.initialize({ startOnLoad: false, securityLevel: 'strict' });
const overview = await readFile(new URL('../../../../docs/architecture/overview.md', import.meta.url), 'utf8');
const schema = JSON.parse(await readFile(new URL('../../../../docs/schema/Exam.json', import.meta.url), 'utf8'));
const views = viewerDiagrams(overview, schemaToMermaid(schema));

test('all three Viewer diagrams are accepted by the actual Mermaid parser', async () => {
  assert.deepEqual(views.map((view) => view.id), ['entities', 'materials', 'types']);
  for (const view of views) {
    assert.ok(await mermaid.parse(view.source), `${view.id} must parse`);
  }
});

test('compact business view keeps all core entities, cardinalities and the passage reference', () => {
  const source = views[0].source;
  for (const name of ['Exam', 'Section', 'QuestionType', 'Question', 'TextSpan', 'Choice', 'Passage']) {
    assert.match(source, new RegExp(`class ${name} \\{`));
  }
  assert.match(source, /Exam "1" \*-- "3" Section/);
  assert.match(source, /Question "0\.\.\*" --> "0\.\.1" Passage : passage_id/);
  assert.match(source, /Question "1" \*-- "1\.\.\*" Choice/);
  assert.doesNotMatch(source, /class (SectionId|ReviewStatus)/);
  assert.match(views[2].source, /class ReviewStatus/);
  assert.match(views[2].source, /Nullable~AudioSegment~ audio_segment/);
});
