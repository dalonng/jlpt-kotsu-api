import Foundation

/// PracticeQuestion 表示面向学习者的公开练习题，包含作答前所需的题目与上下文。
/// 该模型不包含答案、解析或内部来源字段；答案和解析在判分成功后通过 AnswerResult 返回。
struct PracticeQuestion: Codable, Sendable {
  /// id 小题在所属试卷内的唯一标识。
  var id: String

  /// number 原卷小题编号，在所属题组内唯一。
  var number: Int

  /// sectionID 小题所属的固定分类 ID。
  var sectionID: SectionID

  /// questionTypeNumber 所属原卷「問題」的大题编号，对应查询参数 question_type。
  var questionTypeNumber: Int

  /// questionType 所属题组的英文题型标识；nil 时为 null，与整数查询参数 question_type 含义不同。
  @RequiredNullable var questionType: String?

  /// instruction 所属题组说明原文；nil 表示未提供。
  @RequiredNullable var instruction: String?

  /// stem 按原文顺序排列的题干片段，保留题意格式。
  var stem: [TextSpan]

  /// choices 原卷选项及其原始编号，不含正确答案标记。
  var choices: [Choice]

  /// passageID 关联文章标识；nil 表示无文章关联。
  @RequiredNullable var passageID: String?

  /// passage 按 PassageID 展开的本卷公开文章；无关联时为 nil。
  @RequiredNullable var passage: PracticePassage?

  /// audioSegment 相对于本卷音频开头的区间；nil 表示尚未提供，当前不附带媒体下载地址。
  @RequiredNullable var audioSegment: AudioSegment?

  /// reviewStatus 题目的复核状态；待复核内容可供查看，但当前服务不对其判分。
  var reviewStatus: ReviewStatus

  init(
    id: String, number: Int, sectionID: SectionID, questionTypeNumber: Int,
    questionType: String? = nil, instruction: String? = nil, stem: [TextSpan], choices: [Choice],
    passageID: String? = nil, passage: PracticePassage? = nil, audioSegment: AudioSegment? = nil,
    reviewStatus: ReviewStatus
  ) {
    self.id = id
    self.number = number
    self.sectionID = sectionID
    self.questionTypeNumber = questionTypeNumber
    self.questionType = questionType
    self.instruction = instruction
    self.stem = stem
    self.choices = choices
    self.passageID = passageID
    self.passage = passage
    self.audioSegment = audioSegment
    self.reviewStatus = reviewStatus
  }

  private enum CodingKeys: String, CodingKey {
    case id
    case number
    case sectionID = "section_id"
    case questionTypeNumber = "question_type_number"
    case questionType = "question_type"
    case instruction
    case stem
    case choices
    case passageID = "passage_id"
    case passage
    case audioSegment = "audio_segment"
    case reviewStatus = "review_status"
  }
}
