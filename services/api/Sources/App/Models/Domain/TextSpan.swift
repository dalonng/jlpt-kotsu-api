import Foundation

/// TextSpan 表示一个有序文本片段，用于题干或阅读文章并保留必要格式。
struct TextSpan: Codable, Sendable {
  /// text 片段原文，保留日文、空格、填空和星号等具有题意的字符。
  var text: String

  /// underline 该片段是否带下划线；这是来源模型唯一可省略的字段，省略时按 false 处理。
  var underline: Bool

  init(text: String, underline: Bool = false) {
    self.text = text
    self.underline = underline
  }

  private enum CodingKeys: String, CodingKey {
    case text
    case underline
  }

  init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    text = try container.decode(String.self, forKey: .text)
    underline =
      container.contains(.underline) ? try container.decode(Bool.self, forKey: .underline) : false
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(text, forKey: .text)
    if underline { try container.encode(true, forKey: .underline) }
  }
}
