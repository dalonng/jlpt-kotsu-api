# 本地开发与 Docker

| 文件 | 职责 | 使用范围 |
| --- | --- | --- |
| `compose.yaml` | 定义服务、网络与数据卷等基础配置。 | 所有环境 |
| `compose.dev.yaml` | 覆盖或扩展基础配置，适配本地开发。 | 本地开发 |
| `.dockerignore` | 排除不需要进入 Docker Build Context 的文件。 | 构建镜像 |
| `Dockerfile` | 使用 Swift 6.4.2 构建 release API 镜像。 | 容器运行与部署 |

## 模式 A：本机运行后端（推荐 Swift 开发）

在 `services/api` 中使用 Xcode 或 Swift CLI 运行和调试后端：

```sh
just dev
# 不使用 just 时：swift run jlpt-api
```

Docker 只负责 PostgreSQL、Redis 等外部依赖。当前 API 只读取 JSON 题库，没有外部依赖，因此本地开发无需启动任何 Docker 容器。

本机加载题库时使用宿主机路径：

```sh
EXAM_FILE=../../data/exams/2026-07/n2-exam.example.json swift run jlpt-api
```

开发时使用 `compose.yaml` 与 `compose.dev.yaml` 的合并配置。开发覆盖将 API 放在 `container` profile 下，默认不启动它；后续接入依赖时，在基础文件中定义服务、网络和数据卷，在开发文件中配置本地端口与挂载。

```sh
# 检查开发配置；当前没有默认启动的服务
docker compose -f compose.yaml -f compose.dev.yaml config --quiet
```

`compose.dev.yaml` 需要通过 `-f` 显式指定，Compose 不会根据这个文件名自动加载它。配置合并规则见 [Docker 文档](https://docs.docker.com/compose/how-tos/multiple-compose-files/merge/)。

## 容器运行与检查

需要检查镜像或以容器方式运行 API 时，在 `services/api` 目录执行：

```sh
docker compose up --build -d --wait api
curl -i http://localhost:8080/healthz
docker compose logs -f api
docker compose down
```

也可使用 `just docker-build`、`just docker-up`、`just docker-logs` 与 `just docker-down`。

首次构建会下载 Swift 镜像与锁定的 SwiftPM 依赖，并编译宏插件。Dockerfile 使用 Swift 6.4.2 的 Ubuntu 24.04 [官方构建镜像与 slim 运行镜像](https://github.com/swiftlang/swift-docker)，最终镜像只复制 release 可执行程序及其资源，以 UID 10001 的非 root 用户运行。构建上下文仅包含 Swift 包输入，不包含本地 `.env`、构建缓存或题库。

基础配置默认监听宿主机的 8080 端口并启动为空题库，不依赖宿主机的题库目录。开发覆盖提供只读挂载：将仓库的 `data/exams` 目录挂载到容器的 `/data/exams`。显式指定 `api` 服务会启用该服务的 profile，便于检查本地题库在容器中的加载行为：

```sh
# 单卷；EXAM_FILE 使用容器内路径
EXAM_FILE=/data/exams/2026-07/n2-exam.example.json \
  docker compose -f compose.yaml -f compose.dev.yaml up --build -d --wait api

# 外部题库目录；EXAM_DATA_DIR 使用宿主机路径，EXAM_DIR 使用容器内路径
EXAM_DATA_DIR=/absolute/path/to/exams EXAM_DIR=/data/exams \
  docker compose -f compose.yaml -f compose.dev.yaml up -d --wait api

# 停止开发配置中的 API 容器
docker compose -f compose.yaml -f compose.dev.yaml --profile container down
```

`EXAM_FILE` 与 `EXAM_DIR` 互斥；目录模式只读取该目录直属的 JSON 文件。挂载源必须已存在，且容器用户须有目录遍历与文件读取权限。更新题库后，通过 `docker compose -f compose.yaml -f compose.dev.yaml restart api` 重新加载；修改环境变量后需再次使用相同的 Compose 文件执行 `up -d --wait api`，并提供所需变量。

Compose 可通过 shell 环境变量或 `services/api/.env` 设置下列选项。这是 Compose 的变量替换功能；本机运行的 API 与 justfile 仍不自动读取 `.env`，需由 Xcode 或 shell 注入环境变量。

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `API_PORT` | `8080` | 宿主机映射端口；容器内保持 8080。 |
| `EXAM_DATA_DIR` | `../../data/exams` | 仅开发覆盖使用的宿主机题库目录，相对路径以 `services/api` 为基准。 |
| `EXAM_FILE` | 空 | 要加载的单卷容器内路径。 |
| `EXAM_DIR` | 空 | 要加载的题库容器内目录。 |
| `SHUTDOWN_TIMEOUT` | `10s` | 应用优雅停机时限。 |
| `STOP_GRACE_PERIOD` | `30s` | Docker 停机等待时间，须大于应用停机时限。 |

无需 Compose 时也可直接使用镜像：

```sh
docker build -t jlpt-kotsu-api:local .
docker run --rm --name jlpt-api -p 8080:8080 --stop-timeout 30 jlpt-kotsu-api:local
```

Docker 健康检查请求 `/healthz`，表示进程存活。可通过 `docker compose ps` 或 `docker inspect` 查看健康状态。入口直接运行 API，SIGTERM 会传递给应用以触发优雅停机；运行日志输出至标准输出。
