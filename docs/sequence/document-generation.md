# Document Generation

本时序描述仓库当前已实现的 `just doc` 流程。执行前先通过 `just spec-install` 安装依赖。

```mermaid
sequenceDiagram
    actor Developer as 开发者
    participant Just as just
    participant Npm as npm scripts
    participant Compiler as TypeSpec compiler
    participant Converter as 图形转换脚本
    participant Viewer as Viewer 打包脚本
    participant Files as 输出文件

    Developer->>Just: just doc
    Just->>Npm: npm --prefix packages/shared/jlpt-spec run doc
    Npm->>Compiler: npm run build
    Compiler->>Compiler: 编译 src/main.tsp
    Compiler->>Files: 写入 docs/schema/Exam.json
    Compiler->>Files: 写入 docs/api/openapi.yaml
    Compiler->>Files: 写入 docs/viewer/type-details.html 和 style.css
    Compiler-->>Npm: 编译成功
    Npm->>Converter: npm run export:mermaid
    Converter->>Files: 读取 Exam.json
    Files-->>Converter: JSON Schema
    Converter->>Files: 写入 docs/uml/class-model.mermaid
    Converter-->>Npm: Mermaid 导出成功
    Npm->>Converter: npm run export:plantuml
    Converter->>Files: 读取 Exam.json
    Files-->>Converter: JSON Schema
    Converter->>Files: 写入 docs/uml/class-model.puml
    Converter-->>Npm: PlantUML 导出成功
    Npm->>Viewer: npm run build:viewer
    Viewer->>Files: 读取逻辑模型图和完整 Mermaid 类图
    Viewer->>Files: 写入关系图首页和本地脚本、样式
    Viewer-->>Npm: Viewer 生成成功
    Npm-->>Just: 成功退出
    Just-->>Developer: 文档生成完成
```

各步骤顺序执行，前一步失败时停止，不继续执行后续步骤。过程中已写出的文件可能保留，修复后重新运行 `just doc` 即可更新。

| 命令 | 执行范围 |
| --- | --- |
| `just spec-install` | 安装锁定依赖 |
| `just spec-check` | 检查类型，不生成文件 |
| `just doc` | 编译类型详情、JSON Schema 和 OpenAPI，导出类图，再打包实体关系 Viewer |
| `just view` | 执行 `doc`，再启动本地 Viewer 服务（Python 3，端口 8082） |

PDF 识别、答案匹配和人工复核的流程见 [结构化指南](../guides/structuring.md)。
