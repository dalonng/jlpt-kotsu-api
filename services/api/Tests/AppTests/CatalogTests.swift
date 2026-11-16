import Foundation
import Testing

@testable import App

private func catalogFixture() throws -> Exam {
  let url = try #require(
    Bundle.module.url(forResource: "example", withExtension: "json", subdirectory: "Fixtures"))
  return try ExamDecoder.decode(Data(contentsOf: url))
}

private func catalogFor(_ exam: Exam) throws -> ExamCatalog {
  ExamCatalog(repository: try MemoryExamRepository(exams: [exam]))
}

private func expectCatalogError<T>(_ code: String, _ operation: () throws -> T) {
  do {
    _ = try operation()
    Issue.record("Expected API error \(code)")
  } catch let error as APIError {
    #expect(error.code == code)
  } catch {
    Issue.record("Expected API error \(code), received \(error)")
  }
}

@Test func catalogQueryFiltersAndResourceErrorsPreserveTheHTTPContract() throws {
  let exam = try catalogFixture()
  let catalog = try catalogFor(exam)
  let listed = try catalog.list()
  #expect(listed.count == 1)
  #expect(listed.first?.id == exam.id)
  #expect(try catalog.find(exam.id).date == "2026-07")
  let sections = try catalog.sections(exam.id)
  #expect(sections.map(\.id) == [.languageKnowledge, .reading, .listening])
  #expect(sections[0].questionTypes[0].questionCount == 1)
  #expect(sections[1].questionTypes.isEmpty)
  #expect(try catalog.questions(exam.id).count == 1)
  #expect(
    try catalog.questions(exam.id, filter: .init(section: "language_knowledge", questionType: 1))
      .count == 1)
  #expect(try catalog.questions(exam.id, filter: .init(section: "reading")).isEmpty)
  #expect(try catalog.questions(exam.id, filter: .init(questionType: 999)).isEmpty)
  expectCatalogError("invalid_filter") {
    try catalog.questions(exam.id, filter: .init(section: "unknown"))
  }
  expectCatalogError("invalid_filter") {
    try catalog.questions(exam.id, filter: .init(questionType: -1))
  }
  expectCatalogError("exam_not_found") { try catalog.find("missing") }
  expectCatalogError("exam_not_found") { try catalog.question("missing", "missing") }
  expectCatalogError("question_not_found") { try catalog.question(exam.id, "missing") }
}

@Test func gradingUsesOriginalChoiceNumbersAndOnlyVerifiedKnownAnswers() throws {
  var exam = try catalogFixture()
  let questionID = exam.sections[0].questionTypes[0].questions[0].id
  // These are synthetic test choices; they are not asserted as real exam answers.
  exam.sections[0].questionTypes[0].questions[0].choices = [
    Choice(number: 2, text: "A"), Choice(number: 7, text: "B"),
  ]
  exam.sections[0].questionTypes[0].questions[0].answer = 7
  let pending = try catalogFor(exam)
  expectCatalogError("answer_unavailable") {
    try pending.checkAnswer(exam.id, questionID, choice: 2)
  }
  exam.sections[0].questionTypes[0].questions[0].reviewStatus = .verified
  let verified = try catalogFor(exam)
  let right = try verified.checkAnswer(exam.id, questionID, choice: 7)
  let wrong = try verified.checkAnswer(exam.id, questionID, choice: 2)
  #expect(right.correct)
  #expect(!wrong.correct)
  #expect(right.answer == 7)
  #expect(right.choiceNumber == 7)
  #expect(right.explanation == nil)
  expectCatalogError("invalid_choice") { try verified.checkAnswer(exam.id, questionID, choice: 1) }
  expectCatalogError("question_not_found") {
    try verified.checkAnswer(exam.id, "missing", choice: 7)
  }
  exam.sections[0].questionTypes[0].questions[0].answer = nil
  let unknownAnswer = try catalogFor(exam)
  expectCatalogError("answer_unavailable") {
    try unknownAnswer.checkAnswer(exam.id, questionID, choice: 7)
  }
}

@Test func catalogProjectionsIncludeContextButNeverExposeSourceOrAnswerData() throws {
  var exam = try catalogFixture()
  let questionID = exam.sections[0].questionTypes[0].questions[0].id
  exam.sections[0].questionTypes[0].questions[0].answer = 2
  exam.sections[0].questionTypes[0].questions[0].explanation = "Private explanation"
  exam.sections[0].questionTypes[0].questions[0].passageID = "p1"
  exam.passages = [
    Passage(
      id: "p1", content: [TextSpan(text: "文章")], sourceRefs: [SourceRef(file: "exam", page: 1)],
      reviewStatus: .pending)
  ]
  let question = try catalogFor(exam).question(exam.id, questionID)
  #expect(question.passage?.content.first?.text == "文章")
  #expect(question.stem[1].underline)
  let data = try JSONEncoder().encode(question)
  let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
  func inspect(_ value: Any) {
    if let object = value as? [String: Any] {
      for (key, child) in object {
        #expect(!["answer", "explanation", "source", "sources", "source_refs"].contains(key))
        inspect(child)
      }
    } else if let items = value as? [Any] {
      for item in items { inspect(item) }
    }
  }
  inspect(object)
  #expect(object["audio_segment"] is NSNull)
  let encoded = String(decoding: data, as: UTF8.self)
  #expect(!encoded.contains(".pdf"))
  #expect(!encoded.contains("Private explanation"))
}

@Test func repositoryAndCatalogResultsHaveIndependentValueSemantics() throws {
  var input = try catalogFixture()
  let original = input.sections[0].questionTypes[0].questions[0].stem[0].text
  let questionID = input.sections[0].questionTypes[0].questions[0].id
  let repository = try MemoryExamRepository(exams: [input])
  input.sections[0].questionTypes[0].questions[0].stem[0].text = "Changed input"
  var listed = try repository.list()
  listed[0].sources["exam"] = "changed.pdf"
  listed[0].sections[0].questionTypes[0].questions[0].stem[0].text = "Changed list"
  var found = try repository.find(input.id)
  #expect(found.sections[0].questionTypes[0].questions[0].stem[0].text == original)
  #expect(found.sources["exam"] != "changed.pdf")
  found.sections[0].questionTypes[0].questions[0].stem[0].text = "Changed find"
  let catalog = ExamCatalog(repository: repository)
  var projected = try catalog.question(input.id, questionID)
  projected.stem[0].text = "Changed DTO"
  #expect(try catalog.question(input.id, questionID).stem[0].text == original)
  #expect(
    try repository.find(input.id).sections[0].questionTypes[0].questions[0].stem[0].text == original
  )
}

@Test func catalogSupportsConcurrentReadsWithoutSharedMutableState() async throws {
  let exam = try catalogFixture()
  let catalog = try catalogFor(exam)
  let expected = exam.sections[0].questionTypes[0].questions[0].stem[0].text
  let results = try await withThrowingTaskGroup(of: Bool.self) { group in
    for _ in 0..<20 {
      group.addTask {
        var questions = try catalog.questions(exam.id)
        let valid = questions.count == 1 && questions[0].stem[0].text == expected
        questions[0].stem[0].text = "Local task mutation"
        return valid
      }
    }
    var results: [Bool] = []
    for try await result in group { results.append(result) }
    return results
  }
  #expect(results.count == 20)
  #expect(results.allSatisfy { $0 })
  #expect(try catalog.questions(exam.id)[0].stem[0].text == expected)
}

@Test func fileRepositoryLoadsOnlyDirectJSONAndFailsInvalidConfiguredSources() throws {
  let temporary = FileManager.default.temporaryDirectory.appendingPathComponent(
    "jlpt-catalog-tests-\(UUID().uuidString)", isDirectory: true)
  try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
  defer { try? FileManager.default.removeItem(at: temporary) }
  let empty = try FileExamRepository.load()
  #expect(try empty.list().isEmpty)
  #expect(throws: (any Error).self) { try FileExamRepository.load(directory: temporary.path) }
  var exam = try catalogFixture()
  let first = temporary.appendingPathComponent("first.json")
  try JSONEncoder().encode(exam).write(to: first)
  let single = try FileExamRepository.load(file: first.path)
  #expect(try single.list().count == 1)
  exam.id = "aaa-other-exam"
  try JSONEncoder().encode(exam).write(to: temporary.appendingPathComponent("second.json"))
  let nested = temporary.appendingPathComponent("nested", isDirectory: true)
  try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
  try Data("not valid JSON".utf8).write(to: nested.appendingPathComponent("ignored.json"))
  let multiple = try FileExamRepository.load(directory: temporary.path)
  #expect(try multiple.list().map(\.id) == ["aaa-other-exam", "jlpt-n2-2026-07"])
  try JSONEncoder().encode(exam).write(to: temporary.appendingPathComponent("duplicate.json"))
  #expect(throws: (any Error).self) { try FileExamRepository.load(directory: temporary.path) }
  try FileManager.default.removeItem(at: temporary.appendingPathComponent("duplicate.json"))
  try Data("{\"id\":\"invalid\"}".utf8).write(to: temporary.appendingPathComponent("broken.json"))
  #expect(throws: (any Error).self) { try FileExamRepository.load(directory: temporary.path) }
  #expect(throws: (any Error).self) {
    try FileExamRepository.load(file: first.path, directory: temporary.path)
  }
  #expect(throws: (any Error).self) {
    try FileExamRepository.load(file: temporary.appendingPathComponent("missing.json").path)
  }
}

private struct UnavailableCatalogRepository: ExamRepository {
  struct Failure: Error {}
  func list() throws -> [Exam] { throw Failure() }
  func find(_ id: String) throws -> Exam { throw Failure() }
}

@Test func servicePropagatesRepositoryFailuresRatherThanReturningEmptyData() {
  let catalog = ExamCatalog(repository: UnavailableCatalogRepository())
  #expect(throws: UnavailableCatalogRepository.Failure.self) { try catalog.list() }
  #expect(throws: UnavailableCatalogRepository.Failure.self) { try catalog.find("exam") }
  #expect(throws: UnavailableCatalogRepository.Failure.self) { try catalog.sections("exam") }
  #expect(throws: UnavailableCatalogRepository.Failure.self) { try catalog.questions("exam") }
  #expect(throws: UnavailableCatalogRepository.Failure.self) { try catalog.question("exam", "q1") }
  #expect(throws: UnavailableCatalogRepository.Failure.self) {
    try catalog.checkAnswer("exam", "q1", choice: 1)
  }
}
