import Foundation

/// Exam 表示一份完整的结构化试卷，是分类、小题、文章与来源的归属边界。
/// 来源 JSON 中除 TextSpan.Underline 外的模型字段均须出现；指针字段可为 null，数组可为空但不可为 null。
/// 字段存在性和跨记录约束由 ExamDecoder.decode、validate 检查，不因构造结构体而自动校验。
struct Exam: Codable, Sendable {
  /// schemaVersion 数据格式版本，当前要求非空字符串，未限定版本枚举。
  var schemaVersion: String

  /// id 试卷唯一标识，在同一已加载题库中不可重复。
  var id: String

  /// level 考试级别，例如 N2；当前仅要求非空，未限定为 N1～N5 枚举。
  var level: String

  /// date 考试年月，格式为 YYYY-MM，月份范围为 01～12。
  var date: String

  /// sources 来源键到文件路径的映射，必含 exam、answers、audio，可扩展其他键；路径相对于本 JSON 所在目录。
  var sources: [String: String]

  /// passages 本卷共用的阅读文章，文章 ID 在卷内唯一；尚未录入时使用空数组。
  var passages: [Passage]

  /// sections 固定三个分类，依次为言語知識、読解、聴解，ID 和日文标题须匹配。
  var sections: [Section]

  private enum CodingKeys: String, CodingKey {
    case schemaVersion = "schema_version"
    case id
    case level
    case date
    case sources
    case passages
    case sections
  }
}
