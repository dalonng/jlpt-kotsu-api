import Foundation

/// Choice 表示一道小题的原卷选项，保留实际编号和文本。
struct Choice: Codable, Sendable {
  /// number 原卷选项编号，为题内唯一的正整数，不要求连续，也不是数组下标。
  var number: Int

  /// text 选项原文，不附加推测内容或答案提示。
  var text: String

  private enum CodingKeys: String, CodingKey {
    case number
    case text
  }
}
