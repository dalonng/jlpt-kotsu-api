import Vapor
import VaporMacros

/// HealthController 声明健康检查与兼容别名，由宏生成 RouteCollection。
@Controller
struct HealthController: Sendable {
  @GET("health")
  func health(req: Request) throws -> Response {
    try JSONResponse.make(HealthResponse(status: "ok"))
  }

  @GET("healthz")
  func healthz(req: Request) throws -> Response {
    try health(req: req)
  }
}
