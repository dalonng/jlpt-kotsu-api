import Foundation

/// QuestionTypeSummary 表示一个题组的公开摘要，不包含具体小题或答案。
struct QuestionTypeSummary: Codable, Sendable {
  /// number 题组在所属分类内的原卷大题编号。
  var number: Int

  /// type 英文题型标识；nil 表示尚未提取或确认。
  @RequiredNullable var type: String?

  /// instruction 题组说明原文；nil 表示未提供。
  @RequiredNullable var instruction: String?

  /// questionCount 该题组当前已加载的小题数量，0 不代表原卷没有小题。
  var questionCount: Int

  init(number: Int, type: String? = nil, instruction: String? = nil, questionCount: Int) {
    self.number = number
    self.type = type
    self.instruction = instruction
    self.questionCount = questionCount
  }

  private enum CodingKeys: String, CodingKey {
    case number
    case type
    case instruction
    case questionCount = "question_count"
  }
}
