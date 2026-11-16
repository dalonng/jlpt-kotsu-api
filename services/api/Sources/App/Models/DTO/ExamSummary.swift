import Foundation

/// ExamSummary 表示公开的试卷元数据，不包含题目、答案或来源路径。
struct ExamSummary: Codable, Sendable {
  /// id 题库内唯一的试卷标识，用于后续分类、题目与作答请求。
  var id: String

  /// level 考试级别，原样使用领域模型中的字符串。
  var level: String

  /// date 考试年月，格式为 YYYY-MM。
  var date: String

  private enum CodingKeys: String, CodingKey {
    case id
    case level
    case date
  }
}
