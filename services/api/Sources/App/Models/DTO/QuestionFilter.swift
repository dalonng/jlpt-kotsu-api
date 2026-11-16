import Foundation

/// QuestionFilter 表示题目查询用例的筛选条件；同时填写多个条件时按交集筛选。
struct QuestionFilter: Codable, Sendable {
  /// section 分类 ID；空字符串表示不按分类筛选，非空时须为三大固定分类之一。
  var section: String

  /// questionType 原卷大题编号；0 表示不筛选，非零时须为正整数，不是英文题型标识。
  var questionType: Int

  init(section: String = "", questionType: Int = 0) {
    self.section = section
    self.questionType = questionType
  }

  private enum CodingKeys: String, CodingKey {
    case section
    case questionType = "question_type"
  }
}
