import HTTPTypes
import Logging
import Vapor

/// APIErrorMiddleware 保证所有路径（含未知资源、未知路由和错误方法）遵循同一错误契约。
struct APIErrorMiddleware: Middleware {
  let registeredRoutes: [Route]

  func respond(to request: Request, chainingTo next: any Responder) async throws -> Response {
    let response: Response
    do {
      let allowed = allowedMethods(for: request.url.path)
      guard !allowed.isEmpty else {
        return try finish(
          JSONResponse.error(status: .notFound, code: "not_found", message: "Route not found"),
          for: request)
      }
      guard allowed.contains(request.method.rawValue) else {
        var failure = try JSONResponse.error(
          status: .methodNotAllowed, code: "method_not_allowed", message: "Method not allowed")
        failure.headers[.allow] = allowed.joined(separator: ", ")
        return finish(failure, for: request)
      }
      response = try await next.respond(to: request)
    } catch let error as APIError {
      let status: HTTPResponse.Status =
        switch error {
        case .examNotFound, .questionNotFound: .notFound
        case .answerUnavailable: .conflict
        case .invalidChoice, .invalidFilter: .badRequest
        }
      response = try JSONResponse.error(status: status, code: error.code, message: error.message)
    } catch let error as HTTPAPIError {
      response = try JSONResponse.error(
        status: error.status, code: error.code, message: error.message)
    } catch let error as any AbortError where error.status == .contentTooLarge {
      var failure = try JSONResponse.error(
        status: .contentTooLarge, code: "payload_too_large", message: "Request body exceeds 64 KiB")
      // Preserve transport advice (e.g. Connection: close) for rejected streamed bodies.
      for field in error.headers { failure.headers.append(field) }
      response = failure
    } catch is RouteNotFound {
      response = try JSONResponse.error(
        status: .notFound, code: "not_found", message: "Route not found")
    } catch let error as any AbortError where error.status == .badRequest {
      response = try JSONResponse.error(
        status: .badRequest, code: "invalid_request", message: "Invalid request")
    } catch {
      Logger.current.error("Request failed", metadata: ["error": "\(error)"])
      response = try JSONResponse.error(
        status: .internalServerError, code: "internal_error", message: "Internal server error")
    }
    return finish(response, for: request)
  }

  private func finish(_ response: Response, for request: Request) -> Response {
    guard request.method == .head else { return response }
    var result = response
    let length = result.headers[.contentLength]
    result.body = .empty
    result.headers[.contentLength] = length
    return result
  }

  /// 从实际注册路由计算 Allow，避免再维护一份独立 URL 表。
  private func allowedMethods(for path: String) -> [String] {
    guard path.hasPrefix("/"), !path.hasSuffix("/"), !path.contains("//") else { return [] }
    let segments = path.dropFirst().split(separator: "/").map {
      String($0).removingPercentEncoding ?? String($0)
    }
    var allowed: [String] = []
    for route in registeredRoutes {
      let components = route.path.filter { if case .constant("") = $0 { false } else { true } }
      guard components.count == segments.count,
        zip(components, segments).allSatisfy({ component, segment in
          switch component {
          case .constant(let literal): literal == segment
          case .parameter, .anything: true
          case .partialParameter, .catchall: false
          }
        })
      else { continue }
      for method in route.method == .get ? ["GET", "HEAD"] : [route.method.rawValue]
      where !allowed.contains(method) {
        allowed.append(method)
      }
    }
    return allowed
  }
}
