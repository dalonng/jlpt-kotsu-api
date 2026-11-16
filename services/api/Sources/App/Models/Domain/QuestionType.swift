import Foundation

/// QuestionType 表示原卷的一个「問題」题组，其下包含多道小题。
/// 它是分类内的题组，不是言語知識、読解、聴解三大分类。
struct QuestionType: Codable, Sendable {
  /// number 原卷大题编号，为所属分类内唯一的正整数。
  var number: Int

  /// type 英文题型标识，例如 kanji_reading；nil 表示尚未提取或确认。
  @RequiredNullable var type: String?

  /// instruction 题组说明原文；nil 表示尚未提供，来源 JSON 中仍须保留此字段。
  @RequiredNullable var instruction: String?

  /// questions 按原卷顺序保存的小题；尚未录入时使用空数组。
  var questions: [Question]

  init(number: Int, type: String? = nil, instruction: String? = nil, questions: [Question]) {
    self.number = number
    self.type = type
    self.instruction = instruction
    self.questions = questions
  }

  private enum CodingKeys: String, CodingKey {
    case number
    case type
    case instruction
    case questions
  }
}
