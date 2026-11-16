/// APIError 表示稳定的业务错误，HTTP 状态映射由传输层负责。
enum APIError: Error, Sendable, Equatable {
  case examNotFound
  case questionNotFound
  case answerUnavailable
  case invalidChoice
  case invalidFilter

  var code: String {
    switch self {
    case .examNotFound: "exam_not_found"
    case .questionNotFound: "question_not_found"
    case .answerUnavailable: "answer_unavailable"
    case .invalidChoice: "invalid_choice"
    case .invalidFilter: "invalid_filter"
    }
  }

  var message: String {
    switch self {
    case .examNotFound: "Exam not found"
    case .questionNotFound: "Question not found"
    case .answerUnavailable: "A verified answer is not available"
    case .invalidChoice: "choice_number is not a choice for this question"
    case .invalidFilter: "Invalid section or question_type filter"
    }
  }
}
