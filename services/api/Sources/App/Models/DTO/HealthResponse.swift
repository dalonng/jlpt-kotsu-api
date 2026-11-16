import Foundation

/// HealthResponse 表示 HTTP 服务存活状态，不承诺题库完整或外部依赖可用。
struct HealthResponse: Codable, Sendable {
  /// status 存活检查成功时固定返回 ok。
  var status: String

  private enum CodingKeys: String, CodingKey {
    case status
  }
}
