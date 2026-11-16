import Foundation

/// Passage 表示独立保存的阅读文章，可由本卷多道小题通过 PassageID 引用。
struct Passage: Codable, Sendable {
  /// id 本卷内唯一且非空的文章标识。
  var id: String

  /// title 文章标题；nil 表示未提供标题，来源 JSON 中仍须保留此字段。
  @RequiredNullable var title: String?

  /// content 按原文顺序排列的文本片段，至少一项，保留下划线信息。
  var content: [TextSpan]

  /// sourceRefs 文章在 PDF 中的位置，至少一项；跨页文章可包含多个引用。
  var sourceRefs: [SourceRef]

  /// reviewStatus 文章的人工复核状态，不由作答操作修改。
  var reviewStatus: ReviewStatus

  init(
    id: String, title: String? = nil, content: [TextSpan], sourceRefs: [SourceRef],
    reviewStatus: ReviewStatus
  ) {
    self.id = id
    self.title = title
    self.content = content
    self.sourceRefs = sourceRefs
    self.reviewStatus = reviewStatus
  }

  private enum CodingKeys: String, CodingKey {
    case id
    case title
    case content
    case sourceRefs = "source_refs"
    case reviewStatus = "review_status"
  }
}
