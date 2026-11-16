import Foundation

/// Section 表示试卷中的一个固定分类，包含该分类的题组。
struct Section: Codable, Sendable {
  /// id 分类标识，只能是 LanguageKnowledge、Reading 或 Listening。
  var id: SectionID

  /// title 与 ID 对应的固定日文标题，由试卷校验保证一致。
  var title: String

  /// questionTypes 按原卷顺序排列的题组；未录入的分类仍保留空数组。
  var questionTypes: [QuestionType]

  private enum CodingKeys: String, CodingKey {
    case id
    case title
    case questionTypes = "question_types"
  }
}
