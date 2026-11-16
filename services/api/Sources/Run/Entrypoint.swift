import App

/// HTTP 服务入口，依赖组装与退出处理位于 App 模块。
@main
enum Entrypoint {
  static func main() async throws {
    try await runAPI()
  }
}
