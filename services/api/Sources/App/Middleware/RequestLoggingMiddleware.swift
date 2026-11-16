import Logging
import Vapor

/// RequestLoggingMiddleware 记录每次 HTTP 请求的路径、结果状态和处理耗时。
struct RequestLoggingMiddleware: Middleware {
  func respond(to request: Request, chainingTo next: any Responder) async throws -> Response {
    let started = ContinuousClock.now
    let response = try await next.respond(to: request)
    Logger.current.info(
      "HTTP request",
      metadata: [
        "method": "\(request.method.rawValue)", "path": "\(request.url.path)",
        "status": "\(response.status.code)", "duration": "\(started.duration(to: .now))",
      ])
    return response
  }
}
