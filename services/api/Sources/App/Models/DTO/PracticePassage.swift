import Foundation

/// PracticePassage 表示随练习题返回的公开文章，不包含内部 PDF 来源引用。
struct PracticePassage: Codable, Sendable {
  /// id 文章在所属试卷内的唯一标识。
  var id: String

  /// title 文章标题；nil 时响应为 null，表示未提供标题。
  @RequiredNullable var title: String?

  /// content 按原文顺序排列的文章片段，保留下划线信息。
  var content: [TextSpan]

  /// reviewStatus 文章的复核状态，供客户端区分待复核与已复核内容。
  var reviewStatus: ReviewStatus

  init(id: String, title: String? = nil, content: [TextSpan], reviewStatus: ReviewStatus) {
    self.id = id
    self.title = title
    self.content = content
    self.reviewStatus = reviewStatus
  }

  private enum CodingKeys: String, CodingKey {
    case id
    case title
    case content
    case reviewStatus = "review_status"
  }
}
