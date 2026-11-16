import { build } from 'esbuild';
import { readFile, writeFile, mkdir, copyFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';
import { viewerDiagrams } from './viewer-diagrams.mjs';

const project = fileURLToPath(new URL('../', import.meta.url));
const docs = resolve(project, '../../../docs');
const output = resolve(docs, 'viewer');
const overview = await readFile(resolve(docs, 'architecture/overview.md'), 'utf8');
const full = await readFile(resolve(docs, 'uml/class-model.mermaid'), 'utf8');
const views = viewerDiagrams(overview, full);
// The JSON stays inert even if a future diagram contains HTML-like text.
const data = JSON.stringify(views).replaceAll('<', '\\u003c');
await mkdir(output, { recursive: true });
await build({
  entryPoints: [resolve(project, 'scripts/viewer/viewer.js')],
  outfile: resolve(output, 'viewer.js'), bundle: true, format: 'iife',
  minify: true, target: ['es2022'], legalComments: 'external',
});
await copyFile(resolve(project, 'scripts/viewer/viewer.css'), resolve(output, 'viewer.css'));
await writeFile(resolve(output, 'typespec-program.html'), `<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
  <title>JLPT 领域模型 · 实体关系</title>
  <link rel="stylesheet" href="viewer.css">
  <script id="diagram-data" type="application/json">${data}</script>
  <script src="viewer.js" defer></script>
</head>
<body>
  <header class="page-header">
    <div><p class="eyebrow">JLPT KOTSU / DOMAIN MODEL</p><h1>领域模型与实体关系</h1>
    <p class="intro">从试卷到每一道题，查看对象如何组成、引用与关联。</p></div>
    <a class="details-link" href="type-details.html">查看类型与字段详情 ↗</a>
  </header>
  <main>
    <section class="diagram-card" aria-label="实体关系图">
      <div class="card-heading"><div class="tabs" role="tablist" aria-label="关系图视角">
        ${views.map((view, index) => `<button type="button" role="tab" id="tab-${view.id}" aria-controls="diagram-panel" aria-selected="${index === 0}" tabindex="${index === 0 ? 0 : -1}" data-view="${view.id}">${view.title}</button>`).join('')}
      </div><span class="badge">本地渲染 · 无需 CDN</span></div>
      <div id="diagram-panel" role="tabpanel" aria-labelledby="tab-entities">
        <p id="view-description" class="description">${views[0].description}</p>
        <div class="toolbar" role="group" aria-label="图表工具">
          <button type="button" id="zoom-out" aria-label="缩小图表">−</button>
          <output id="zoom-level" aria-live="polite">100%</output>
          <button type="button" id="zoom-in" aria-label="放大图表">＋</button>
          <button type="button" id="fit">适应窗口</button>
          <button type="button" id="actual-size">原始大小</button>
          <button type="button" id="download">下载 SVG</button>
          <span class="hint">拖动平移，或使用滚动条浏览</span>
        </div>
        <div id="stage" tabindex="0" role="region" aria-label="可滚动的实体关系图；使用方向键滚动">
          <div id="canvas"></div>
        </div>
        <p id="status" class="status" role="status">正在生成关系图…</p>
      </div>
    </section>
    <section class="reading-guide" aria-label="图例">
      <div><h2>先看包含，再看引用</h2><p>Exam → Section → QuestionType → Question 是主要层级；Question 通过 passage_id 引用本卷文章。</p></div>
      <div><h2>数量如何阅读</h2><p><code>1</code> 恰好一个 · <code>0..1</code> 可选一个 · <code>0..*</code> 零到多个 · <code>1..*</code> 至少一个</p></div>
      <div><h2>关系线如何阅读</h2><p>实心菱形表示组成，箭头表示关联，空心三角表示继承。业务实体是逻辑模型；完整类型保留 Schema 结构。</p></div>
    </section>
    <details class="source"><summary>查看当前 Mermaid 源码</summary><pre id="source-text"></pre></details>
    <noscript><p class="status">请启用 JavaScript 查看关系图，也可直接打开 <a href="type-details.html">类型详情</a>。</p></noscript>
  </main>
</body></html>`, 'utf8');
console.log(`Relationship Viewer: ${output}/typespec-program.html`);
