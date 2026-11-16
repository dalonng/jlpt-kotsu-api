# 配置模板

[.env.example](.env.example) 记录 API 环境变量配置示例。本机通过 Swift CLI、`just run` 或 `just dev` 启动时不会自动加载 `.env` 文件，应由 Xcode 或 shell 注入变量。

`EXAM_FILE`、`EXAM_DIR` 的相对路径以进程工作目录为基准，与模板文件位置无关。配置的结构定义和读取逻辑位于 `Sources/App/Configuration/APIConfiguration.swift`。

Docker Compose 使用服务根目录的 `.env` 进行变量替换，包括通过 `just docker-up` 等命令调用时。容器中的题库路径与本机路径不同，具体配置见 [开发与 Docker 配置](../deploy/README.md)。
