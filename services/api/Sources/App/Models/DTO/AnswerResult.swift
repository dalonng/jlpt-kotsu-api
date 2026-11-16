import Foundation

/// AnswerResult 表示一次单题判分结果，仅在题目已复核且答案可用时返回。
/// 该结果不会自动保存为答题历史，也不会修改题目的复核状态。
struct AnswerResult: Codable, Sendable {
  /// examID 本次作答所属的试卷标识。
  var examID: String

  /// questionID 本次作答的小题标识，在所属试卷内唯一。
  var questionID: String

  /// choiceNumber 学习者提交的原卷选项编号，不是数组下标。
  var choiceNumber: Int

  /// correct 提交选项是否与已复核的答案一致。
  var correct: Bool

  /// answer 已复核的正确选项编号，在判分成功后返回。
  var answer: Int

  /// explanation 已有解析；nil 时响应为 null，表示暂未提供解析。
  @RequiredNullable var explanation: String?

  init(
    examID: String, questionID: String, choiceNumber: Int, correct: Bool, answer: Int,
    explanation: String? = nil
  ) {
    self.examID = examID
    self.questionID = questionID
    self.choiceNumber = choiceNumber
    self.correct = correct
    self.answer = answer
    self.explanation = explanation
  }

  private enum CodingKeys: String, CodingKey {
    case examID = "exam_id"
    case questionID = "question_id"
    case choiceNumber = "choice_number"
    case correct
    case answer
    case explanation
  }
}
