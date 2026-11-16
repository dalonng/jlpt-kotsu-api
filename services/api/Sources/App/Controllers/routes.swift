import Vapor

/// routes 注册 HTTP 契约，并使用项目中间件统一错误、方法校验和请求日志。
func routes(_ app: Application, catalog: ExamCatalog) async throws {
  try await app.register(collection: HealthController())
  let exams = app.grouped("v1", "exams")
  try await exams.register(collection: ExamController(catalog: catalog))
  try await exams.register(collection: AnswerController(catalog: catalog))
  var middleware = Middlewares()
  middleware.use(RequestLoggingMiddleware())
  middleware.use(APIErrorMiddleware(registeredRoutes: app.routes.all))
  app.middleware = middleware
}
