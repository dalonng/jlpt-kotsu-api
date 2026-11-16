/// MemoryExamRepository 在启动后保持不可变，Swift 值语义保证返回数据与仓库相互独立。
struct MemoryExamRepository: ExamRepository {
  private let exams: [String: Exam]
  private let ids: [String]

  init(exams: [Exam]) throws {
    var indexed: [String: Exam] = [:]
    for exam in exams {
      try exam.validate()
      guard indexed[exam.id] == nil else {
        throw ConfigurationError("duplicate exam id \(exam.id)")
      }
      indexed[exam.id] = exam
    }
    self.exams = indexed
    self.ids = indexed.keys.sorted()
  }

  func list() throws -> [Exam] { ids.compactMap { exams[$0] } }

  func find(_ id: String) throws -> Exam {
    guard let exam = exams[id] else { throw APIError.examNotFound }
    return exam
  }
}
