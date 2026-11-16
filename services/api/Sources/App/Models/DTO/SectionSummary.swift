import Foundation

/// SectionSummary 表示分类及其题组摘要，按领域模型的固定分类顺序返回。
struct SectionSummary: Codable, Sendable {
  /// id 固定分类标识：language_knowledge、reading 或 listening。
  var id: SectionID

  /// title 与分类 ID 对应的固定日文标题。
  var title: String

  /// questionTypes 按原卷顺序排列的题组摘要；未录入时为空数组。
  var questionTypes: [QuestionTypeSummary]

  private enum CodingKeys: String, CodingKey {
    case id
    case title
    case questionTypes = "question_types"
  }
}
