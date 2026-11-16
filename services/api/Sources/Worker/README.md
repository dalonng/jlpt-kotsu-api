# Worker 入口预留

用于后续异步任务或定时任务。当前没有具体任务，也未声明 Worker 可执行 target。

确定需求后，在 `Package.swift` 添加对应 target；用例与数据访问分别放入 App 模块的 `Services`、`Repositories`。
