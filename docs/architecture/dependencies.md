# Dependencies

## 领域依赖

```mermaid
flowchart TD
    Entry["src/main.tsp"] --> Exams["JLPT.Exams"]
    Entry --> Materials["JLPT.Materials"]
    Entry --> Common["JLPT.Common"]
    Exams --> Materials
    Exams --> Common
    Materials --> Common
```

箭头表示使用或导入关系。`common` 保存基础类型；`materials` 使用正整数和秒数；`exams` 使用基础类型、来源引用和音频结构。基础模块不依赖试卷领域。

## 工具依赖

直接依赖声明在 [package.json](../../packages/shared/jlpt-spec/package.json)，安装结果由 [package-lock.json](../../packages/shared/jlpt-spec/package-lock.json) 锁定。

| 依赖 | 用途 |
| --- | --- |
| `@typespec/compiler` | 检查 TypeSpec，并运行 emitter |
| `@typespec/json-schema` | 输出题库 JSON 的结构约束 |
| `@typespec/openapi3` | 输出 OpenAPI 3.1 领域类型契约 |
| `@typespec/html-program-viewer` | 输出本地 HTML 类型视图 |
| `yaml` | 项目中的 YAML 解析工具依赖 |
| `mermaid` | 浏览器内将关系图源码渲染为 SVG |
| `esbuild` | 将 Viewer 与 Mermaid 打包为本地脚本 |
| `jsdom` | 为自动测试提供文本净化所需的 DOM，以实际 Mermaid 解析器验证图表语法 |
| Node.js 内置模块 | 图形转换中的文件操作、路径处理和测试 |
| `just` | 仓库命令入口，调用 npm scripts |
| Python 3 | `just view` 的本地 HTTP 静态文件服务 |

Mermaid 与 PlantUML 导出脚本共用 Schema 解析逻辑，读取编译生成的 `Exam.json`。图形输出是文本源码，预览或渲染工具由使用者的编辑器环境提供。

## 输出依赖

```mermaid
flowchart LR
    Types["TypeSpec 源码"] --> Compiler["TypeSpec compiler"]
    Compiler --> Schema["docs/schema/Exam.json"]
    Compiler --> OpenAPI["docs/api/openapi.yaml"]
    Compiler --> Details["docs/viewer/type-details.html"]
    Schema --> Converter["schema-to-diagram.mjs"]
    Converter --> Mermaid["docs/uml/class-model.mermaid"]
    Converter --> PlantUML["docs/uml/class-model.puml"]
    Mermaid --> ViewerBuild["build-viewer.mjs"]
    Logical["docs/architecture/overview.md"] --> ViewerBuild
    ViewerBuild --> Viewer["docs/viewer/typespec-program.html 和本地资源"]
```

生成命令及执行顺序见 [文档生成时序](../sequence/document-generation.md)。
