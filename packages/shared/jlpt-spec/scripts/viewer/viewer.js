import mermaid from 'mermaid';

const views = JSON.parse(document.querySelector('#diagram-data').textContent);
const stage = document.querySelector('#stage');
const canvas = document.querySelector('#canvas');
const status = document.querySelector('#status');
const tabs = [...document.querySelectorAll('[data-view]')];
const controls = [...document.querySelectorAll('.toolbar button')];
const cache = new Map();
let active = views[0];
let svg, width = 1, height = 1, scale = 1, request = 0;

mermaid.initialize({
  startOnLoad: false, securityLevel: 'strict', theme: 'base', look: 'classic', layout: 'dagre',
  fontFamily: 'system-ui, -apple-system, sans-serif',
  themeVariables: { primaryColor: '#eef7f4', primaryTextColor: '#183d34', primaryBorderColor: '#548b79', lineColor: '#607d8b', secondaryColor: '#eef3f8', tertiaryColor: '#fff9eb', fontSize: '15px' },
  class: { useMaxWidth: false, htmlLabels: false },
});

function zoom(next, center = true) {
  if (!svg) return;
  const x = (stage.scrollLeft + stage.clientWidth / 2) / scale;
  const y = (stage.scrollTop + stage.clientHeight / 2) / scale;
  scale = Math.max(.1, Math.min(3, next));
  svg.style.width = `${width * scale}px`;
  svg.style.height = `${height * scale}px`;
  document.querySelector('#zoom-level').textContent = `${Math.round(scale * 100)}%`;
  if (center) {
    stage.scrollLeft = x * scale - stage.clientWidth / 2;
    stage.scrollTop = y * scale - stage.clientHeight / 2;
  }
}

function fit() {
  zoom(Math.min(1, (stage.clientWidth - 48) / width, (stage.clientHeight - 48) / height), false);
  stage.scrollLeft = stage.scrollTop = 0;
}

async function show(view) {
  const token = ++request;
  active = view;
  tabs.forEach((tab) => {
    const selected = tab.dataset.view === view.id;
    tab.setAttribute('aria-selected', selected);
    tab.tabIndex = selected ? 0 : -1;
  });
  document.querySelector('#diagram-panel').setAttribute('aria-labelledby', `tab-${view.id}`);
  document.querySelector('#view-description').textContent = view.description;
  document.querySelector('#source-text').textContent = view.source;
  status.textContent = '正在生成关系图…';
  status.classList.remove('error');
  controls.forEach((button) => button.disabled = true);
  stage.setAttribute('aria-busy', 'true');
  try {
    let rendered = cache.get(view.id);
    if (!rendered) {
      rendered = (await mermaid.render(`model-${view.id}`, view.source)).svg;
      cache.set(view.id, rendered);
    }
    if (token !== request) return;
    canvas.innerHTML = rendered;
    svg = canvas.querySelector('svg');
    svg.setAttribute('role', 'img');
    svg.setAttribute('aria-label', `${view.title}关系图`);
    const box = svg.viewBox.baseVal;
    width = box.width; height = box.height;
    if (!(width > 0 && height > 0)) throw new Error('图表尺寸无效');
    fit();
    status.textContent = `${view.title}已加载。可放大查看字段、拖动浏览或下载 SVG。`;
    controls.forEach((button) => button.disabled = false);
  } catch (error) {
    if (token !== request) return;
    canvas.replaceChildren(); svg = null;
    status.textContent = `关系图未能加载：${error.message}。可展开下方源码或打开类型详情。`;
    status.classList.add('error');
    console.error(error);
  } finally {
    if (token === request) stage.removeAttribute('aria-busy');
  }
}

tabs.forEach((tab, index) => {
  tab.addEventListener('click', () => show(views.find((view) => view.id === tab.dataset.view)));
  tab.addEventListener('keydown', (event) => {
    const target = event.key === 'ArrowRight' ? (index + 1) % tabs.length
      : event.key === 'ArrowLeft' ? (index + tabs.length - 1) % tabs.length
      : event.key === 'Home' ? 0 : event.key === 'End' ? tabs.length - 1 : null;
    if (target !== null) { event.preventDefault(); tabs[target].focus(); tabs[target].click(); }
  });
});
document.querySelector('#zoom-in').addEventListener('click', () => zoom(scale * 1.25));
document.querySelector('#zoom-out').addEventListener('click', () => zoom(scale / 1.25));
document.querySelector('#fit').addEventListener('click', fit);
document.querySelector('#actual-size').addEventListener('click', () => zoom(1));
document.querySelector('#download').addEventListener('click', () => {
  const exported = svg.cloneNode(true);
  exported.setAttribute('xmlns', 'http://www.w3.org/2000/svg');
  exported.style.width = `${width}px`; exported.style.height = `${height}px`;
  const url = URL.createObjectURL(new Blob([new XMLSerializer().serializeToString(exported)], { type: 'image/svg+xml' }));
  const link = document.createElement('a');
  link.href = url; link.download = `jlpt-${active.id}.svg`; link.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
});
let drag;
stage.addEventListener('pointerdown', (event) => {
  if (event.button !== 0) return;
  drag = { x: event.clientX, y: event.clientY, left: stage.scrollLeft, top: stage.scrollTop };
  stage.setPointerCapture(event.pointerId); stage.classList.add('dragging');
});
stage.addEventListener('pointermove', (event) => {
  if (!drag) return;
  stage.scrollLeft = drag.left - (event.clientX - drag.x);
  stage.scrollTop = drag.top - (event.clientY - drag.y);
});
function endDrag() { drag = null; stage.classList.remove('dragging'); }
stage.addEventListener('pointerup', endDrag);
stage.addEventListener('pointercancel', endDrag);
stage.addEventListener('lostpointercapture', endDrag);
let previousWidth = stage.clientWidth;
new ResizeObserver(() => {
  if (previousWidth !== stage.clientWidth) { previousWidth = stage.clientWidth; fit(); }
}).observe(stage);
show(active);
