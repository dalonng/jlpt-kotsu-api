import { createTypeSpecLibrary, emitFile, getTypeName, resolvePath } from '@typespec/compiler';
import { $onEmit as emitOfficialViewer, renderProgram } from '@typespec/html-program-viewer';

const escapeHtml = (text) => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

export const $lib = createTypeSpecLibrary({ name: 'jlpt-viewer', diagnostics: {} });

/** The upstream static emitter skips child namespaces; render each project namespace explicitly. */
export async function $onEmit(context) {
  await emitOfficialViewer(context);
  const namespaces = [];
  function visit(namespace) {
    if (getTypeName(namespace).startsWith('JLPT.')) namespaces.push(namespace);
    for (const child of namespace.namespaces.values()) visit(child);
  }
  visit(context.program.getGlobalNamespaceType());

  const navigation = namespaces.map((namespace, index) =>
    `<a href="#namespace-${index}">${escapeHtml(getTypeName(namespace))}</a>`).join(' · ');
  const sections = namespaces.map((namespace, index) => {
    const program = new Proxy(context.program, {
      get(target, key) {
        return key === 'getGlobalNamespaceType' ? () => namespace : Reflect.get(target, key);
      },
    });
    return `<section id="namespace-${index}"><h2>${escapeHtml(getTypeName(namespace))}</h2>${renderProgram(program)}</section>`;
  }).join('\n');

  await emitFile(context.program, {
    path: resolvePath(context.emitterOutputDir, 'type-details.html'),
    content: `<!DOCTYPE html>
<html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>JLPT TypeSpec Viewer</title><link rel="stylesheet" href="style.css">
<style>body{margin:24px;font:16px system-ui;line-height:1.5}nav{position:sticky;top:0;background:white;padding:12px 0;border-bottom:1px solid #ddd}section{scroll-margin-top:70px;margin:32px 0}a{color:#1761a0}li{margin:4px 0}</style>
</head><body><a href="typespec-program.html">← 实体关系图</a><h1>JLPT 类型详情</h1><p>由官方 TypeSpec 渲染器生成。点击命名空间跳转，使用浏览器查找定位模型或字段。</p><nav>${navigation}</nav>${sections}</body></html>`,
  });
}
