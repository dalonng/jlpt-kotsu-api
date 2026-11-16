/// ExamCatalog 实现试卷查询与无状态判分，不执行请求期间的文件读取。
struct ExamCatalog: Sendable {
  private let repository: any ExamRepository

  init(repository: any ExamRepository) { self.repository = repository }

  func list() throws -> [ExamSummary] {
    try repository.list().map { ExamSummary(id: $0.id, level: $0.level, date: $0.date) }
  }

  func find(_ id: String) throws -> ExamSummary {
    let exam = try repository.find(id)
    return ExamSummary(id: exam.id, level: exam.level, date: exam.date)
  }

  func sections(_ id: String) throws -> [SectionSummary] {
    try repository.find(id).sections.map { section in
      SectionSummary(
        id: section.id, title: section.title,
        questionTypes: section.questionTypes.map {
          QuestionTypeSummary(
            number: $0.number, type: $0.type, instruction: $0.instruction,
            questionCount: $0.questions.count)
        })
    }
  }

  func questions(_ id: String, filter: QuestionFilter = .init()) throws -> [PracticeQuestion] {
    let exam = try repository.find(id)
    guard filter.questionType >= 0,
      filter.section.isEmpty || SectionID(rawValue: filter.section) != nil
    else {
      throw APIError.invalidFilter
    }
    return exam.sections.flatMap { section -> [PracticeQuestion] in
      guard filter.section.isEmpty || filter.section == section.id.rawValue else { return [] }
      return section.questionTypes.flatMap { group -> [PracticeQuestion] in
        guard filter.questionType == 0 || filter.questionType == group.number else { return [] }
        return group.questions.map { projection($0, section: section, group: group, exam: exam) }
      }
    }
  }

  func question(_ examID: String, _ questionID: String) throws -> PracticeQuestion {
    let exam = try repository.find(examID)
    let (section, group, question) = try locate(questionID, in: exam)
    return projection(question, section: section, group: group, exam: exam)
  }

  func checkAnswer(_ examID: String, _ questionID: String, choice: Int) throws -> AnswerResult {
    let exam = try repository.find(examID)
    let (_, _, question) = try locate(questionID, in: exam)
    guard question.choices.contains(where: { $0.number == choice }) else {
      throw APIError.invalidChoice
    }
    guard question.reviewStatus == .verified, let answer = question.answer else {
      throw APIError.answerUnavailable
    }
    return AnswerResult(
      examID: examID, questionID: questionID, choiceNumber: choice,
      correct: choice == answer, answer: answer, explanation: question.explanation)
  }

  private func locate(_ id: String, in exam: Exam) throws -> (Section, QuestionType, Question) {
    for section in exam.sections {
      for group in section.questionTypes {
        if let question = group.questions.first(where: { $0.id == id }) {
          return (section, group, question)
        }
      }
    }
    throw APIError.questionNotFound
  }

  private func projection(_ question: Question, section: Section, group: QuestionType, exam: Exam)
    -> PracticeQuestion
  {
    let passage = question.passageID.flatMap { id in exam.passages.first(where: { $0.id == id }) }
      .map {
        PracticePassage(
          id: $0.id, title: $0.title, content: $0.content, reviewStatus: $0.reviewStatus)
      }
    return PracticeQuestion(
      id: question.id, number: question.number, sectionID: section.id,
      questionTypeNumber: group.number, questionType: group.type, instruction: group.instruction,
      stem: question.stem, choices: question.choices, passageID: question.passageID,
      passage: passage, audioSegment: question.audioSegment, reviewStatus: question.reviewStatus)
  }
}
