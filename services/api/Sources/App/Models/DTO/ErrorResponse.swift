import Foundation

/// ErrorResponse 是 HTTP 错误响应的统一外层结构。
struct ErrorResponse: Codable, Sendable {
  /// error 本次请求失败的错误码与说明。
  var error: ErrorDetail

  private enum CodingKeys: String, CodingKey {
    case error
  }
}
