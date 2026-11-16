# Documentation

JLPT Kotsu 的需求、领域分析与模型生成文档入口。所有模型定义、生成脚本、示例及配套资料已在本仓库维护。

```text
docs/
├── README.md
├── glossary.md
├── requirements/
│   ├── README.md
│   ├── product-overview.md
│   └── mvp.md
├── architecture/
│   ├── domain-model.md
│   ├── overview.md
│   ├── packages.md
│   └── dependencies.md
├── sequence/
│   └── document-generation.md
├── uml/
│   ├── class-model.puml
│   └── class-model.mermaid
├── viewer/
│   ├── typespec-program.html
│   ├── type-details.html
│   ├── viewer.js
│   ├── viewer.css
│   └── style.css
├── api/
│   └── openapi.yaml
├── schema/
│   └── Exam.json
└── guides/
    └── structuring.md
```

## 导航

| 文档 | 内容 |
| --- | --- |
| [需求索引](requirements/README.md) | 产品目标、首版范围与验收标准 |
| [领域模型分析](architecture/domain-model.md) | 领域对象、业务规则与 Swift 实现映射 |
| [Overview](architecture/overview.md) | 架构概览、领域模型及字段约束 |
| [Packages](architecture/packages.md) | TypeSpec 模块职责和源码位置 |
| [Dependencies](architecture/dependencies.md) | 模块依赖与编译工具依赖 |
| [生成时序](sequence/document-generation.md) | `just doc` 的执行顺序与输出 |
| [PlantUML 类图](uml/class-model.puml) | 自动生成的完整类图源码 |
| [Mermaid 类图](uml/class-model.mermaid) | 自动生成的完整类图源码 |
| [实体关系 Viewer](viewer/typespec-program.html) | 业务实体、来源与音频、完整类型三种可缩放关系图 |
| [类型详情](viewer/type-details.html) | 官方 TypeSpec 渲染器生成的字段和命名空间详情 |
| [OpenAPI](api/openapi.yaml) | 自动生成的领域类型契约，当前没有 API 路由 |
| [JSON Schema](schema/Exam.json) | 自动生成的试卷结构约束 |
| [结构化指南](guides/structuring.md) | PDF 处理流程与验收规则 |
| [Glossary](glossary.md) | 三大分类、问题类型、小题及字段术语 |
| [Vapor 5 后端](../services/api/README.md) | 题库加载、查询、判分与运行方式 |
| [HTTP 接口契约](../services/api/api/openapi.yaml) | 后端实际实现的 HTTP 操作，与领域 OpenAPI 分别维护 |

## 更新文档

在仓库根目录执行：

```sh
just spec-install  # 首次安装锁定的项目依赖
just doc      # 生成 HTML Viewer、OpenAPI 和两种类图
just view     # 生成文档并启动本地 Viewer 服务
```

`schema/`、`api/openapi.yaml`、`uml/class-model.*` 和 `viewer/` 是生成产物，不要手动修改。修改 `packages/shared/jlpt-spec/src/` 中的类型后运行 `just doc`，将生成文档与类型一起提交。需求、架构、时序、指南和术语表为人工维护，模型或流程变化时同步更新。

源码与构建说明见 [TypeSpec 项目](../packages/shared/jlpt-spec/README.md)。原始 PDF、音频和 JSON 示例保留在考试年月目录，例如 [2026-07](../data/exams/2026-07/)。

`just view` 先生成所有文档，再通过 Python 3 在 `127.0.0.1:8082` 启动本地服务。浏览器打开 `http://127.0.0.1:8082/typespec-program.html`，按 Ctrl-C 停止服务。默认显示实体关系图，可切换视角、缩放、拖动、适应窗口及下载 SVG；页面顶部可进入类型与字段详情。图表脚本和样式均打包在本地，不依赖 CDN。后端继续使用 8080 端口。
