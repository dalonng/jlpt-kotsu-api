# JLPT Kotsu

面向日本语能力测试（JLPT）的学习与刷题项目，采用 Monorepo 结构管理客户端、题库管理后台、后端服务及共享定义。

## 项目结构

```text
jlpt-kotsu/
├── docs/
│   ├── requirements/  # 产品需求分析与验收标准
│   └── architecture/  # 领域模型与架构分析
├── data/
│   └── exams/         # 按年月归档的试卷 JSON、PDF 与音频
├── apps/
│   ├── ios/          # SwiftUI iOS 客户端
│   ├── web/          # Web 刷题页与 Landing Page
│   └── admin/        # 题库管理后台（CMS）
├── services/
│   └── api/          # 后端服务
└── packages/
    └── shared/
        └── jlpt-spec/ # TypeSpec 领域模型与文档生成工具
```

## 目录职责

| 目录 | 用途 |
| --- | --- |
| `docs/requirements` | 产品定位、MVP 范围与验收标准，详见 [需求索引](docs/requirements/README.md)。 |
| `docs/architecture` | 领域对象、关系、约束与实现映射，详见 [领域模型分析](docs/architecture/domain-model.md)。 |
| `data/exams` | 自包含的试卷资料与占位示例，详见 [资料说明](data/README.md)。 |
| `apps/ios` | iOS 端学习与刷题体验，使用 SwiftUI 开发。 |
| `apps/web` | 浏览器端刷题体验及产品介绍页面。 |
| `apps/admin` | 题库录入、编辑与管理。 |
| `services/api` | Vapor 5 HTTP 后端，提供业务接口与后端逻辑，详见 [API 开发说明](services/api/README.md)。 |
| `packages/shared/jlpt-spec` | TypeSpec 领域模型、锁定依赖与生成脚本，详见 [模型工程说明](packages/shared/jlpt-spec/README.md)。Swift 类型目前手写维护。 |

## 开发状态

领域模型、分析文档、生成结果及试卷资料均在本仓库维护，无需相邻仓库。Vapor 5 后端已实现基于 JSON 题库的试卷、分类、题目查询与单题答案校验，支持启动时加载与校验、结构化日志和优雅停机。客户端和管理后台目前为目录骨架。

启动后端：

```sh
cd services/api
just run
```

健康检查：`GET http://localhost:8080/healthz`。

默认题库为空。加载示例或正式题库、接口和配置方式见 [API 开发说明](services/api/README.md)。

## 模型与文档

在仓库根目录执行（模型工具需要 Node.js 22.12 或以上、npm，命令入口使用 just）：

```sh
just spec-install # 安装锁定依赖，首次使用时执行
just spec-check   # 检查模型
just spec-test    # 测试转换脚本
just doc          # 生成 Schema、领域 OpenAPI、Viewer 与类图
just view         # 在 8082 端口查看可缩放的实体关系图与类型详情
just api-example  # 启动后端并加载本仓库占位示例
```

完整导航见 [文档索引](docs/README.md)。`docs/api/openapi.yaml` 是领域类型产物；`services/api/api/openapi.yaml` 是 Vapor 5 后端 HTTP 接口契约。
