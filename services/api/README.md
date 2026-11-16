# JLPT Kotsu API

基于 Swift 6 与 Vapor 5 的 JLPT 刷题后端。实现试卷模型、JSON 题库加载与校验、试卷与题目查询、单题答案校验，并提供结构化日志与优雅停机。

领域模型在本仓库的 [TypeSpec 工程](../../packages/shared/jlpt-spec/README.md) 维护，资料整理流程见 [结构化指南](../../docs/guides/structuring.md)。生成的领域 OpenAPI 只有模型；本服务的 HTTP 操作契约独立维护，见 [OpenAPI](api/openapi.yaml)。

业务对象、关系与约束的整理见 [领域模型分析](../../docs/architecture/domain-model.md)。

## 环境要求

- Swift 6.4 或以上；本地验证版本为 Swift 6.4.2。
- macOS 26.2 或以上；也可在满足 Swift 6.4 工具链要求的 Linux 环境构建，当前已在 macOS 与 Docker Linux（arm64）验证。
- [just](https://just.systems/man/en/) 命令运行器，可选；也可直接执行 Swift 命令。

依赖精确锁定为 [Vapor 5.0.0-beta.4](https://github.com/vapor/vapor/tree/5.0.0-beta.4)，该版本仍为预发布版本，API 与 Vapor 4 不同。`Package.resolved` 锁定传递依赖。启用 `MacroRouting` trait，App target 依赖 `VaporMacros`；WebSockets、HTTPClient、Multipart traits 继续关闭。首次构建宏插件需要编译 SwiftSyntax。

## 启动

在项目根目录执行（首次构建会解析依赖）：

```sh
cd services/api
just resolve
just run
```

在另一终端检查服务：

```sh
curl -i http://localhost:8080/healthz
```

返回 HTTP 200 与 `{"status":"ok"}`；`/health` 是兼容别名。健康检查表示服务存活。未配置题库时，试卷列表为 `{"items":[]}`。

## 本地开发与 Docker

Swift 开发采用模式 A：在本机使用 Xcode、`just dev` 或 `swift run jlpt-api` 运行和调试后端，Docker 只运行外部依赖。当前 API 使用 JSON 题库，没有数据库或缓存依赖，本地开发无需启动 Docker。

`compose.yaml` 保存各环境共用的服务配置；`compose.dev.yaml` 覆盖开发配置，默认关闭 API 容器，并提供可选的本地题库只读挂载。后续接入外部依赖时，在这两份文件中分别定义通用配置与开发覆盖。

需要验证容器运行时，在 `services/api` 目录执行：

```sh
docker compose up --build -d --wait api
curl -i http://localhost:8080/healthz
docker compose down
```

镜像使用 Swift 6.4.2 编译 release 程序，以非 root 用户运行，并提供 `/healthz` 健康检查。容器默认使用空题库；本地开发、题库挂载、端口与停机配置见 [开发与 Docker 配置](deploy/README.md)。使用容器运行 API 时，本机无需安装 Swift。

## 加载题库

在启动时读取 JSON 并保存为不可变内存快照，请求期间不读取文件。选择以下一种方式：

```sh
# 单份试卷；从 services/api 目录读取本仓库的模型示例
EXAM_FILE=../../data/exams/2026-07/n2-exam.example.json just run

# 多份试卷；只读取目录直属的 *.json 文件，不递归
EXAM_DIR=/absolute/path/to/exams just run
```

`EXAM_FILE` 和 `EXAM_DIR` 互斥，路径相对于启动时的工作目录。配置的文件不存在、JSON 无效、重复试卷 ID 或目录没有 JSON 文件时，启动失败。修改题库后需要重启服务。

源示例是占位内容，并非转录真题，题目保持 `pending`。它可用于测试读取流程，提交作答时返回 `409 answer_unavailable`。只有 `review_status` 为 `verified` 且 `answer` 非 null 的题目可以判分。

## HTTP 接口

| 方法 | 路径 | 行为 |
| --- | --- | --- |
| GET | `/healthz`、`/health` | 健康检查 |
| GET | `/v1/exams` | 试卷元数据列表，可按 `level`、`date` 精确筛选 |
| GET | `/v1/exams/{examID}` | 单份试卷元数据：`id`、`level`、`date` |
| GET | `/v1/exams/{examID}/sections` | 分类、题组说明与题目数量 |
| GET | `/v1/exams/{examID}/questions` | 题目列表，可按 `section`、`question_type` 筛选 |
| GET | `/v1/exams/{examID}/questions/{questionID}` | 单题及关联文章 |
| POST | `/v1/exams/{examID}/questions/{questionID}/answers` | 校验所选选项并返回答案与解析 |

列表响应使用 `{"items":[...]}`，保留原卷顺序（试卷列表按 ID 排序），空列表始终为 `[]`。题目中的 `question_type_number` 是大题编号，`question_type` 是可为 null 的英文题型标识；查询参数 `question_type` 按大题编号筛选。

```sh
curl 'http://localhost:8080/v1/exams?level=N2&date=2026-07'
curl 'http://localhost:8080/v1/exams/jlpt-n2-2026-07/sections'
curl 'http://localhost:8080/v1/exams/jlpt-n2-2026-07/questions?section=language_knowledge&question_type=1'
curl 'http://localhost:8080/v1/exams/jlpt-n2-2026-07/questions/language_knowledge-1-1'
curl -X POST \
  'http://localhost:8080/v1/exams/jlpt-n2-2026-07/questions/language_knowledge-1-1/answers' \
  -H 'Content-Type: application/json' \
  -d '{"choice_number":2}'
```

可判分题目的响应示例（仅演示格式）：

```json
{
  "exam_id": "jlpt-n2-2026-07",
  "question_id": "language_knowledge-1-1",
  "choice_number": 2,
  "correct": true,
  "answer": 2,
  "explanation": null
}
```

读取接口不包含答案、解析、PDF 来源页码或文件路径；作答成功后才返回答案和解析。题干下划线、原始选项编号、关联文章和音频起止秒数会保留。当前不提供音频文件下载接口。

错误统一使用 `{"error":{"code":"...","message":"..."}}`。未知资源为 404，不支持的方法为 405（含 `Allow`），非法参数或选项为 400，暂无可信答案为 409，作答请求超过 64 KiB 为 413，非 JSON Content-Type 为 415。请求体必须只有一个 `choice_number` 正整数；未知字段、重复字段和尾随 JSON 都会被拒绝。

## 配置

| 环境变量 | 默认值 | 说明 |
| --- | --- | --- |
| `HTTP_ADDR` | `:8080` | HTTP 监听地址，格式为 `host:port`；省略 host 表示监听所有网卡。 |
| `SHUTDOWN_TIMEOUT` | `10s` | 收到 SIGINT / SIGTERM 后优雅停机的最长等待时间，超时发起任务取消；必须为正数。 |
| `EXAM_FILE` | 空 | 单份试卷 JSON 路径；空表示未配置。 |
| `EXAM_DIR` | 空 | 多卷 JSON 目录，与 `EXAM_FILE` 互斥；空表示未配置。 |

通过进程环境变量传入配置：

```sh
HTTP_ADDR=127.0.0.1:9090 SHUTDOWN_TIMEOUT=15s just run
```

`configs/.env.example` 提供配置示例。本机通过 Swift CLI、`just run` 或 `just dev` 启动时不自动读取 `.env` 文件；Docker Compose 的变量替换配置见 [开发与 Docker 配置](deploy/README.md)。`HTTP_ADDR`、`SHUTDOWN_TIMEOUT` 的空值或无效配置会导致启动失败。日志由 swift-log 输出到标准输出，并携带方法、路径、状态码和耗时等结构化元数据。

## 数据校验与范围

- 必填字段必须出现，包括值允许为 null 的字段；仅 `TextSpan.underline` 可省略。数组不能为 null，未知字段、错误类型、重复 JSON 键与尾随数据被拒绝。
- 三大分类必须按 `language_knowledge`、`reading`、`listening` 顺序各出现一次，标题与模型一致。未录入分类仍保留空 `question_types` 数组。
- 校验年月格式、非空 ID、试卷内题目和文章 ID 唯一性、大题编号在分类内唯一、小题编号在题组内唯一、题内选项编号唯一，以及所有编号为正整数。
- 答案必须对应当前题的选项，文章引用必须属于同卷，来源引用必须指向 `sources` 中的 PDF 键；页码为正整数。
- `review_status` 仅接受 `pending` 或 `verified`；音频区间必须为有限数且满足 `0 <= start_seconds < end_seconds`。

尚未读取 PDF 或音频媒体元数据，因此不验证页数与音频时长上限，也不执行 OCR 或自动复核。N2 示例的問題1～9不作为所有级别的通用数量约束。试卷级别与格式版本沿用源模型的字符串定义，未额外限定为枚举。

当前是只读文件题库与无状态判分；没有数据库、账户、答题记录或 CMS 写接口。作答不会修改原始 JSON，也不会自动将题目标记为已复核。

## 常用命令

在 `services/api` 中执行：

```sh
just resolve # 解析锁定的 SwiftPM 依赖
just run     # 启动 jlpt-api
just dev     # 本机运行后端，适合 Xcode / Swift CLI 开发
just build   # 编译可执行程序
just test    # Swift Testing 与 VaporTesting
just check   # 编译并执行所有测试
just fmt     # 格式化 Swift 源码
just lint    # 检查 Swift 源码格式
just docker-build # 构建 release 镜像
just docker-up    # 构建并启动 API 容器，等待健康检查
just docker-down  # 停止并移除 Compose 容器
just docker-logs  # 查看 API 容器日志
```

对应的原生命令为 `swift package resolve`、`swift run jlpt-api`、`swift build --product jlpt-api` 与 `swift test`。构建产物位于 `.build/`，实际路径可通过 `swift build --show-bin-path` 查看；按 Ctrl+C 优雅停止服务。仓库根目录的 `just api-run`、`just api-example`、`just api-check`、`just api-build` 继续可用。

## 工程结构

```text
services/api/
├── Package.swift               # Swift 6 语言模式、target 与 Vapor 5 依赖
├── Package.resolved            # 提交版本管理的依赖锁文件
├── Sources/
│   ├── Run/Entrypoint.swift    # @main async 入口
│   ├── App/
│   │   ├── configure.swift     # 应用组装、监听地址与 ServiceGroup 生命周期
│   │   ├── Configuration/     # HTTP_ADDR 等环境变量校验
│   │   ├── Controllers/       # @Controller、@GET/@POST 路由、严格请求解析
│   │   ├── Middleware/        # 请求日志、统一错误、HEAD 与方法校验
│   │   ├── Services/          # 试卷查询、公开数据转换与判分
│   │   ├── Repositories/      # 仓库协议、文件加载与不可变内存快照
│   │   ├── Models/
│   │   │   ├── Domain/        # 领域模型与枚举，一模型一文件
│   │   │   └── DTO/           # 公开响应模型，一模型一文件
│   │   ├── Validation/        # 严格 JSON、nullable 包装与领域约束
│   │   └── Errors/            # 业务错误与配置错误
│   └── Worker/                # 入口预留说明，未定义可执行 target
├── Tests/AppTests/
│   ├── ModelTests.swift       # 严格 JSON、引用与显式 null
│   ├── CatalogTests.swift     # 查询、判分、加载与值语义隔离
│   ├── ConfigurationTests.swift
│   ├── RouteTests.swift       # VaporTesting 内存 HTTP 契约测试
│   └── Fixtures/example.json  # 占位模型示例
├── api/openapi.yaml            # 保留的 HTTP 接口契约
├── configs/.env.example        # 环境变量模板，不自动读取
├── migrations/                 # 数据库迁移预留说明
├── deploy/                     # 本地开发与 Docker 配置说明
├── scripts/                    # 自动化脚本预留说明
├── Dockerfile                  # 多阶段 release 构建与 slim 运行镜像
├── compose.yaml                # 各环境共用的服务基础配置
├── compose.dev.yaml            # 开发覆盖，默认关闭 API 容器
├── .dockerignore               # 限制镜像构建上下文
├── .gitignore
├── justfile
└── README.md
```

`Run` 是可执行 target，`App` 是可测试的应用库。调用关系为 `Controllers → Services → Repositories`，领域模型与 DTO 均为 `Codable`、`Sendable` 值类型。仓库在启动时加载并校验，之后通过 Swift 值语义与写时复制隔离调用方修改；没有 `@MainActor` 默认隔离或请求期间同步文件读取。

## Macro 路由约定

所有 8 条接口通过宏声明，分为 `HealthController`、`ExamController`、`AnswerController` 三个 `@Controller`。`@GET`、`@POST` 生成处理器包装，`@Controller` 生成 `RouteCollection` 注册逻辑。`routes.swift` 只负责注册控制器与安装全局中间件。

试卷控制器注册在 `/v1/exams` 前缀下，例如：

```swift
@Controller
struct ExamController: Sendable {
  let catalog: ExamCatalog

  @GET(String.self, "questions", String.self)
  func question(req: Request, examID: String, questionID: String) throws -> Response {
    try JSONResponse.make(catalog.question(examID, questionID))
  }
}
```

`String.self` 对应按位置提取的路径参数，直接绑定到 `examID`、`questionID`。当前宏要求第一个参数写作 `req: Request`，生成的内部路径键为 `string0`、`string1`；业务函数使用形参，不手动读取这些内部键。通过 `try await routesBuilder.register(collection:)` 注册，因此配置和路由组装使用 `async throws`。

beta.4 的路由宏尚未提供查询或请求体绑定。查询参数继续检查重复键，作答请求继续通过 `StrictJSON` 校验未知字段、重复键、整数词法和尾随数据。方法宏不支持 `maxBodySize` 参数，64 KiB 上限由 `AnswerController` 的显式收集限制与字节数检查保证。

日志、404/405、HEAD 和统一错误响应属于全局中间件，涵盖未匹配路由；`#Middleware`、认证宏可在后续增加具体路由分组或认证需求时使用。

## 模型与生命周期

所有模型与字段保留中文注释。`Question`、`Passage` 是内部领域模型，`PracticeQuestion`、`PracticePassage` 是公开 DTO，避免 Swift 模块内重名。显式 `CodingKeys` 保留 snake_case JSON 字段，`RequiredNullable` 确保必填 nullable 字段可解码 null，并将 nil 编码为显式 null；只有 `TextSpan.underline` 可以省略且默认 false。

生命周期使用 Vapor 5 的 `Application.run()` 配合 `ServiceGroup`，管理 SIGINT/SIGTERM 与退出超时，正常或异常退出均调用 `app.shutdown()`。日志使用任务局部的 `Logger.current`，请求处理共享不可变 `Sendable` 题库。

当前没有数据库、账户、持久化答题记录或 Worker 任务；相关目录保留说明。Docker 部署入口见 `Dockerfile` 与 `compose.yaml`。默认启动为空题库，正式内容仍需独立整理与复核。
