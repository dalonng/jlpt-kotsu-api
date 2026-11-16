import Foundation

/// ItemsResponse 是列表接口的通用响应外层，T 为列表条目的公开模型类型。
struct ItemsResponse<T: Codable & Sendable>: Codable, Sendable {
  /// items 查询结果列表；无匹配项时接口返回空数组 []，不返回 null。
  var items: [T]

  private enum CodingKeys: String, CodingKey {
    case items
  }
}
