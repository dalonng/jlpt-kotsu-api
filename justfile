# 列出仓库命令
default:
    @just --list

# 安装锁定的 TypeSpec 依赖
spec-install:
    npm --prefix packages/shared/jlpt-spec ci

# 检查领域类型
spec-check:
    npm --prefix packages/shared/jlpt-spec run check

# 测试模型图转换脚本
spec-test:
    npm --prefix packages/shared/jlpt-spec test

# 生成 JSON Schema、领域 OpenAPI、Viewer 和类图
doc:
    npm --prefix packages/shared/jlpt-spec run doc

# 生成文档并启动 Viewer（Ctrl-C 停止）
view: doc
    @echo 'TypeSpec Viewer: http://127.0.0.1:8082/typespec-program.html'
    python3 -m http.server 8082 --bind 127.0.0.1 --directory docs/viewer

# 启动 Vapor 5 后端
api-run:
    just --justfile services/api/justfile run

# 启动 Vapor 5 后端并加载本仓库占位示例
api-example:
    EXAM_DIR= EXAM_FILE=../../data/exams/2026-07/n2-exam.example.json just --justfile services/api/justfile run

# 编译并测试 Vapor 5 后端
api-check:
    just --justfile services/api/justfile check

# 构建 Vapor 5 后端
api-build:
    just --justfile services/api/justfile build
