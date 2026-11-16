import Foundation

/// ErrorDetail 表示面向客户端的稳定错误信息，不暴露内部存储或运行细节。
struct ErrorDetail: Codable, Sendable {
  /// code 供程序识别的稳定错误码，取值定义在 服务的稳定错误码定义。
  var code: String

  /// message 面向客户端的错误说明；内部错误使用通用描述，详细原因写入日志。
  var message: String

  private enum CodingKeys: String, CodingKey {
    case code
    case message
  }
}
