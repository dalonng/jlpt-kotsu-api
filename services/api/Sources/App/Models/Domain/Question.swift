import Foundation

/// Question 表示题组中的一道小题，保存完整题干、选项、答案及追溯信息。
/// 这是内部领域模型；公开练习接口使用 PracticeQuestion，以控制答案和来源字段的返回。
struct Question: Codable, Sendable {
  /// id 本卷内唯一且非空的小题标识，跨卷引用时需同时携带试卷 ID。
  var id: String

  /// number 原卷小题编号，为所属题组内唯一的正整数。
  var number: Int

  /// stem 按原文顺序排列的题干片段，至少一项，保留填空、星号及下划线。
  var stem: [TextSpan]

  /// choices 原卷实际选项，至少一项；保留编号，不补齐为固定数量。
  var choices: [Choice]

  /// answer 正确选项的 number；nil 表示尚无已提供的答案，非 nil 时必须对应已有选项。
  @RequiredNullable var answer: Int?

  /// explanation 已有的答案解析；nil 表示未提供，不自动推测或生成。
  @RequiredNullable var explanation: String?

  /// passageID 关联的本卷 Passage.id；nil 表示无文章关联，非 nil 时引用必须有效。
  @RequiredNullable var passageID: String?

  /// audioSegment 相对于本卷音频的区间；nil 表示尚未提供区间信息。
  @RequiredNullable var audioSegment: AudioSegment?

  /// source 题干在来源 PDF 中的位置，不代替答案或解析的独立来源。
  var source: SourceRef

  /// reviewStatus 题目的人工复核状态；只有 verified 且答案非 nil 时，当前服务才允许判分。
  var reviewStatus: ReviewStatus

  init(
    id: String, number: Int, stem: [TextSpan], choices: [Choice], answer: Int? = nil,
    explanation: String? = nil, passageID: String? = nil, audioSegment: AudioSegment? = nil,
    source: SourceRef, reviewStatus: ReviewStatus
  ) {
    self.id = id
    self.number = number
    self.stem = stem
    self.choices = choices
    self.answer = answer
    self.explanation = explanation
    self.passageID = passageID
    self.audioSegment = audioSegment
    self.source = source
    self.reviewStatus = reviewStatus
  }

  private enum CodingKeys: String, CodingKey {
    case id
    case number
    case stem
    case choices
    case answer
    case explanation
    case passageID = "passage_id"
    case audioSegment = "audio_segment"
    case source
    case reviewStatus = "review_status"
  }
}
