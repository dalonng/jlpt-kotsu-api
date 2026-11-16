# JLPT Kotsu API

基于 Go 标准库的 HTTP 后端，提供路由、环境变量配置、JSON 结构化日志、请求日志、HTTP 超时和优雅停机。当前仅包含健康检查接口，业务功能后续添加。

## 环境要求

- Go 1.27 或以上（本地验证版本为 1.27.4）
- [just](https://just.systems/man/en/) 命令运行器（macOS 可通过 `brew install just` 安装；所有命令也可以直接使用 Go 执行）

## 启动

在项目根目录执行：

```sh
cd services/api
just run
```

在另一终端检查服务：

```sh
curl -i http://localhost:8080/healthz
```

返回 HTTP 200 与 `{"status":"ok"}`。此接口仅表示 HTTP 服务存活，尚不检查数据库等外部依赖。未知路由返回 404，不支持的请求方法返回 405。

## 配置

| 环境变量 | 默认值 | 说明 |
| --- | --- | --- |
| `HTTP_ADDR` | `:8080` | HTTP 监听地址，格式为 `host:port`；省略 host 表示监听所有网卡。 |
| `SHUTDOWN_TIMEOUT` | `10s` | 收到 SIGINT / SIGTERM 后等待在途请求完成的最长时间，必须为正数。 |

通过进程环境变量传入配置：

```sh
HTTP_ADDR=127.0.0.1:9090 SHUTDOWN_TIMEOUT=15s just run
```

`.env.example` 提供配置示例，程序不会自动读取 `.env` 文件。空值或无效配置会导致启动失败。日志以 JSON 格式输出到标准输出。

## 常用命令

在 `services/api` 中执行：

```sh
just        # 列出可用命令
just run    # 启动服务
just build  # 构建 bin/api
just test   # 测试与竞态检测
just vet    # 静态检查
just check  # 静态检查与竞态检测测试
just fmt    # 格式化代码
```

也可直接执行 `go build -o bin/api ./cmd/server`、`go vet ./...` 和 `go test -race ./...`。构建后运行 `./bin/api`，按 Ctrl+C 优雅停止服务。

## 工程结构

```text
services/api/
├── cmd/server/main.go          # 组装依赖、启动 HTTP 服务、处理退出信号
├── internal/
│   ├── config/                # 环境变量配置与校验
│   └── httpapi/               # HTTP 路由与处理器
├── .env.example
├── .gitignore
├── go.mod
├── justfile
└── README.md
```

结构参考 [Go 官方模块布局指南](https://go.dev/doc/modules/layout)。后续在 `internal` 中按业务需要添加服务与数据访问包，在 `cmd/server` 中组装依赖。当前没有第三方依赖，因此无需 `go.sum`。

模块路径暂用 `jlpt-kotsu/services/api`；确定远程仓库地址后，可统一修改 `go.mod` 和内部导入路径。
