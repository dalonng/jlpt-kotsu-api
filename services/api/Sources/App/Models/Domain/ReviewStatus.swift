import Foundation

/// ReviewStatus 表示内容是否已按来源资料人工复核，不记录审核历史。
enum ReviewStatus: String, Codable, Sendable {
  /// 内容待复核，不能作为可信判分依据。
  case pending
  /// 内容已按来源复核；此值不会触发程序对真实性的自动核验。
  case verified
}
