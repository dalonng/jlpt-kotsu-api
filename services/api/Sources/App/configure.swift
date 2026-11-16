import Configuration
import Foundation
import Logging
import ServiceLifecycle
import Vapor

/// 配置监听地址并组装仓库、业务服务与 Vapor 路由；须在应用启动前调用。
func configure(
  _ app: Application, configuration: APIConfiguration, repository: (any ExamRepository)? = nil
) async throws {
  app.serverConfiguration.address = .hostname(configuration.hostname, port: configuration.port)
  let store: any ExamRepository =
    try repository
    ?? FileExamRepository.load(file: configuration.examFile, directory: configuration.examDirectory)
  try await routes(app, catalog: ExamCatalog(repository: store))
}

/// 启动 Vapor 5 HTTP 服务，SIGINT/SIGTERM 由结构化 ServiceGroup 管理。
public func runAPI() async throws {
  let configuration = try APIConfiguration.load()
  LoggingSystem.bootstrap(StreamLogHandler.standardOutput)
  try await withLogger(Logger(label: "jlpt-kotsu.api")) { logger in
    let app = try await makeApplication(configuration: configuration)
    do {
      var lifecycle = ServiceGroupConfiguration(
        services: [app], gracefulShutdownSignals: [.sigterm, .sigint], logger: logger)
      lifecycle.maximumGracefulShutdownDuration = configuration.shutdownTimeout
      let group = ServiceGroup(configuration: lifecycle)
      try await group.run()
      try await app.shutdown()
      logger.info("Server stopped")
    } catch {
      try? await app.shutdown()
      throw error
    }
  }
}

/// 使用已校验的服务配置创建应用；内存 provider 防止宿主环境覆盖监听地址。
func makeApplication(configuration: APIConfiguration) async throws -> Application {
  let reader = ConfigReader(provider: InMemoryProvider(values: [:]))
  let app = try Application(configReader: reader)
  do {
    try await configure(app, configuration: configuration)
    return app
  } catch {
    try? await app.shutdown()
    throw error
  }
}
