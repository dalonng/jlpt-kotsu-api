# JLPT Kotsu

面向日本语能力测试（JLPT）的学习与刷题项目，采用 Monorepo 结构管理客户端、题库管理后台、后端服务及共享定义。

## 项目结构

```text
jlpt-kotsu/
├── apps/
│   ├── ios/          # SwiftUI iOS 客户端
│   ├── web/          # Web 刷题页与 Landing Page
│   └── admin/        # 题库管理后台（CMS）
├── services/
│   └── api/          # 后端服务
└── packages/
    └── shared/       # 共享数据模型与 JLPT 题型定义
```

## 目录职责

| 目录 | 用途 |
| --- | --- |
| `apps/ios` | iOS 端学习与刷题体验，使用 SwiftUI 开发。 |
| `apps/web` | 浏览器端刷题体验及产品介绍页面。 |
| `apps/admin` | 题库录入、编辑与管理。 |
| `services/api` | Go HTTP 后端，提供业务接口与后端逻辑，详见 [API 开发说明](services/api/README.md)。 |
| `packages/shared` | 维护共享数据结构、题型定义与接口约定；跨语言共享方式待定。 |

## 开发状态

已初始化 Go 后端工程，包含健康检查、环境变量配置、结构化日志与优雅停机。客户端、管理后台和共享定义目前为目录骨架。

启动后端：

```sh
cd services/api
just run
```

健康检查：`GET http://localhost:8080/healthz`。
