# JLPT Domain Spec

JLPT 题库的 TypeSpec 项目。统一入口为 `src/main.tsp`，入口模型为 `JLPT.Exams.Exam`，输出 JSON Schema 和 OpenAPI 3.1。

本工程位于 `packages/shared/jlpt-spec/`，需要 Node.js 22.12 或以上及 npm。源码、锁定依赖、生成脚本和所有输出路径都在当前仓库内。

```text
jlpt-spec/
├── package.json
├── package-lock.json
├── tspconfig.yaml
├── scripts/
│   ├── schema-to-diagram.mjs       # 两种格式共用的 Schema 解析逻辑
│   ├── schema-to-mermaid.mjs       # Mermaid 导出入口
│   ├── schema-to-plantuml.mjs      # PlantUML 导出入口
│   ├── viewer-emitter.mjs          # 复用官方渲染器，逐一展示项目命名空间
│   ├── viewer-compat.mjs           # 官方 Viewer 的 Node ESM 加载兼容入口
│   ├── build-viewer.mjs            # 生成关系图首页并打包本地资源
│   ├── viewer-diagrams.mjs         # 从文档与 Schema 产物准备三种视角
│   ├── viewer/                    # 图表交互与样式源码
│   └── *.test.mjs                 # 转换测试
└── src/
    ├── main.tsp
    ├── common/
    │   ├── scalars.tsp       # 正整数、音频秒数
    │   └── enums.tsp         # 通用复核状态
    └── modules/
        ├── materials/
        │   ├── index.tsp
        │   └── models.tsp    # 来源资料、页码引用、音频区间
        └── exams/
            ├── index.tsp
            ├── enums.tsp     # 三大分类固定枚举
            ├── scalars.tsp   # 考试年月
            └── models.tsp    # 试卷、分类、问题类型、小题、文章
```

## 使用

在本目录执行：

```sh
npm ci
npm run check
npm run build
```

编译配置位于 `tspconfig.yaml`。JSON Schema 写入 `../../../docs/schema/`，OpenAPI 写入 [docs/api/openapi.yaml](../../../docs/api/openapi.yaml)。依赖版本通过 `package-lock.json` 锁定；依赖目录和 `tsp-output` 不提交版本管理，`docs` 下的生成文档可随模型一起提交。

## 一键生成模型图

在仓库根目录通过 `justfile` 执行：

```sh
just spec-install # 首次安装依赖
just spec-check   # 检查 TypeSpec
just spec-test    # 测试模型图转换脚本
just doc          # 生成 HTML Viewer、OpenAPI 和两种类图
just view         # 生成文档并启动本地 Viewer 服务
```

内部编译及导出由 npm scripts 串联，转换测试也可在本目录通过 `npm test` 执行。在本目录执行 `npm run doc` 能生成全部模型文档。根目录另提供 Vapor 5 后端的启动与检查命令。

`just doc` 的最后一步生成 [关系图首页](../../../docs/viewer/typespec-program.html)，包含“业务实体”“来源与音频”“完整类型”三个视角，支持缩放、平移、适应窗口和 SVG 下载。业务视角从逻辑模型文档提取并精简字段，完整类型从 Schema 生成的 Mermaid 类图读取。Mermaid 与交互代码由 esbuild 打包为本地 `viewer.js`，样式为 `viewer.css`，无需在线 CDN。

官方静态渲染器逐一输出 `JLPT.*` 命名空间，补齐上游 static emitter 跳过子命名空间的问题；结果保留为 [type-details.html](../../../docs/viewer/type-details.html) 和 `style.css`，从关系图首页可进入字段详情。`just view` 生成文档后启动本地 HTTP 服务，浏览器打开 `http://127.0.0.1:8082/typespec-program.html`，按 Ctrl-C 停止服务。

Viewer 使用独立版本号：`0.88.0` 兼容本项目 compiler `1.18.0`。该发行包使用 CommonJS 外部引用加载 React，`viewer-compat.mjs` 在编译进程中提供解析器；`check` 和 `build` 均使用此兼容入口。升级后若上游修复此问题，可移除该入口。

转换脚本直接读取 `../../../docs/schema/Exam.json`，使用 Node.js 内置模块，无需安装第三方图形 CLI。输出为 [class-model.mermaid](../../../docs/uml/class-model.mermaid) 和 [class-model.puml](../../../docs/uml/class-model.puml)；生成文件不要手动修改。`doc` 同时生成图形源码与关系图 Viewer，SVG 在浏览器中渲染。`just spec-test` 使用实际 Mermaid 解析器校验三种图表语法，并检查关键实体及关联数量未丢失。

脚本处理本项目 emitter 生成的本地 `$defs` 引用、枚举、数组、可空联合、`allOf` 继承和固定元组。三大分类以 `sections_1`～`sections_3` 的关联表示元组顺序。未知引用及不支持的内联继承会报错，避免生成缺失关系的图。

两种图共用 Schema 解析逻辑，支持相同的模型关系。PlantUML 使用 `enum`、`Nullable<T>` 和 UML 多重性表达枚举、可空类型及数量约束，语法参考 [PlantUML 类图文档](https://plantuml.com/class-diagram)。

两种图都是模型结构视图；年月格式、标题常量、数值范围和跨字段校验仍以 TypeSpec、JSON Schema 及数据模型约定为准。这里的脚本不转换任意 OpenAPI 文件。

## 模块关系

- `common`：跨模块共享的基础类型，命名空间 `JLPT.Common`。
- `materials`：PDF 与音频来源领域，命名空间 `JLPT.Materials`，依赖 `common`。
- `exams`：试卷领域，命名空间 `JLPT.Exams`，依赖 `common` 和 `materials`。

三大分类是固定枚举；`Exam.sections` 使用固定三元素元组。每个分类下的每个「問題」为一个 `QuestionType`，其中包含小题 `Question`。保留现有 JSON 字段结构。

本 TypeSpec 工程当前只定义领域模型，生成的 OpenAPI 的 `paths` 为空，领域类型保存在 `components.schemas`。配置保留未被接口引用的领域类型。Vapor 5 后端实际 HTTP 接口单独维护在 [services/api/api/openapi.yaml](../../../services/api/api/openapi.yaml)，`just doc` 不覆盖它。若未来用 TypeSpec 定义操作，可按业务模块增加 `operations.tsp`，并明确与 HTTP 契约的同步方式。

TypeSpec 编译检查类型定义；生成的 Schema 可检查 JSON 结构。唯一性、引用目标、答案对应关系、音频时长等跨字段或跨文件规则仍需另外校验，详见 [数据模型](../../../docs/architecture/overview.md)。

配置参考：[TypeSpec 配置](https://typespec.io/docs/handbook/configuration/configuration/)、[JSON Schema emitter](https://typespec.io/docs/emitters/json-schema/reference/emitter/)。
