import Foundation

/// SourceRef 表示内容在来源 PDF 中的位置，使用来源映射键而非直接文件路径。
struct SourceRef: Codable, Sendable {
  /// file Exam.sources 中已有且指向 PDF 的来源键，例如 exam 或 answers。
  var file: String

  /// page 从 1 开始的 PDF 页码；当前仅验证正整数，页数上限须另行核对。
  var page: Int

  private enum CodingKeys: String, CodingKey {
    case file
    case page
  }
}
