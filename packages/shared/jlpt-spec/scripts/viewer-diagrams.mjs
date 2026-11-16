// The overview keeps the documented business topology, with a small selection
// of fields. Enums and all other fields remain visible in the complete view.
function compactEntities(source) {
  const entities = new Set(['Exam', 'Section', 'QuestionType', 'Question', 'TextSpan', 'Choice', 'Passage']);
  const fields = new Set(['id', 'level', 'date', 'number', 'type', 'title', 'text', 'underline']);
  const blocks = [...source.matchAll(/class (\w+)\s*\{([\s\S]*?)\n\s*\}/g)]
    .filter((match) => entities.has(match[1]))
    .map((match) => {
      const selected = match[2].split('\n').map((line) => line.trim())
        .filter((line) => fields.has(line.split(/\s+/).at(-1))).slice(0, 3);
      return `class ${match[1]} {\n${selected.map((line) => `  ${line}`).join('\n')}\n}`;
    });
  if (blocks.length !== entities.size) throw new Error('Business overview is missing a core entity');
  const relations = source.split('\n').filter((line) => {
    const relation = line.trim().match(/^(\w+)\s+.*?(?:\*--|-->)\s+(?:"[^"]*"\s+)?(\w+)\b/);
    return relation && entities.has(relation[1]) && entities.has(relation[2]);
  });
  return ['classDiagram', 'direction LR', ...blocks, ...relations].join('\n');
}

export function viewerDiagrams(overview, full) {
  const diagrams = [...overview.matchAll(/```mermaid\s*\n(classDiagram[\s\S]*?)\n```/g)].map((match) => match[1]);
  if (diagrams.length !== 2) throw new Error('Expected the entity and material class diagrams in architecture/overview.md');
  return [
    { id: 'entities', title: '业务实体', description: '查看试卷、分类、题组、小题、选项与文章的包含和引用关系。仅保留关键字段；全部字段和枚举见“完整类型”。', source: compactEntities(diagrams[0]) },
    { id: 'materials', title: '来源与音频', description: '查看来源文件、PDF 页码与音频区间。SourceFile 是 sources 映射的一条逻辑记录。', source: diagrams[1] },
    { id: 'types', title: '完整类型', description: '由当前 JSON Schema 自动生成，包含全部字段、枚举、基础类型与继承关系。字符串 ID 的业务引用见“业务实体”。', source: full },
  ];
}
