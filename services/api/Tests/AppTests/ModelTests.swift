import Foundation
import Testing

@testable import App

private func modelFixture() throws -> Data {
  let url = try #require(
    Bundle.module.url(forResource: "example", withExtension: "json", subdirectory: "Fixtures"))
  return try Data(contentsOf: url)
}

private func modelExample() throws -> Exam { try ExamDecoder.decode(modelFixture()) }

@Test func sourceModelRoundTripPreservesNullableFieldsAndFormatting() throws {
  let exam = try modelExample()
  #expect(exam.id == "jlpt-n2-2026-07")
  let question = exam.sections[0].questionTypes[0].questions[0]
  #expect(question.answer == nil)
  #expect(question.reviewStatus == .pending)
  #expect(!question.stem[0].underline)
  #expect(question.stem[1].underline)
  let data = try JSONEncoder().encode(exam)
  let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
  let sections = try #require(object["sections"] as? [[String: Any]])
  let groups = try #require(sections[0]["question_types"] as? [[String: Any]])
  let questions = try #require(groups[0]["questions"] as? [[String: Any]])
  #expect(questions[0]["answer"] is NSNull)
  #expect(questions[0]["audio_segment"] is NSNull)
  let spans = try #require(questions[0]["stem"] as? [[String: Any]])
  #expect(spans[0]["underline"] == nil)
  #expect(spans[1]["underline"] as? Bool == true)
  #expect(try ExamDecoder.decode(data).id == exam.id)
}

@Test func strictJSONRejectsDuplicatesEscapedDuplicatesAndTrailingValues() throws {
  let fixture = String(decoding: try modelFixture(), as: UTF8.self)
  for (original, replacement) in [
    (#""id": "jlpt-n2-2026-07""#, #""id": "jlpt-n2-2026-07", "id": "other""#),
    (#""id": "jlpt-n2-2026-07""#, #""id": "jlpt-n2-2026-07", "\u0069d": "other""#),
    (#""exam": "n2-exam.pdf""#, #""exam": "n2-exam.pdf", "exam": "other.pdf""#),
    (#""answer": null"#, #""answer": null, "answer": 1"#),
  ] {
    let modified = fixture.replacingOccurrences(of: original, with: replacement)
    #expect(modified != fixture)
    #expect(throws: (any Error).self) { try ExamDecoder.decode(Data(modified.utf8)) }
  }
  for text in [
    "", "null", "{} {}", fixture + " {}", fixture + " broken", "{", #"{"x":1,}"#, #"[1,]"#,
    #"{"x":01}"#,
  ] {
    #expect(throws: (any Error).self) { try ExamDecoder.decode(Data(text.utf8)) }
  }
}

@Test func sourceShapeRejectsMissingUnknownNullAndWrongTypedFields() throws {
  let source = String(decoding: try modelFixture(), as: UTF8.self)
  for (original, replacement) in [
    (#""answer": null,"#, ""),
    (#""level": "N2""#, #""level": null"#),
    (#""passages": []"#, #""passages": null"#),
    (#""passages": []"#, #""passages": {}"#),
    (#""answer": null"#, #""answer": null, "extra": 1"#),
    (#""number": 1,"#, #""number": 1.0,"#),
    (#""number": 1,"#, #""number": 1e0,"#),
    (#""number": 1,"#, #""number": 1.5,"#),
    (#""underline": true"#, #""underline": null"#),
    (#""review_status": "pending""#, #""review_status": "approved""#),
  ] {
    let modified = source.replacingOccurrences(of: original, with: replacement)
    #expect(modified != source)
    #expect(throws: (any Error).self) { try ExamDecoder.decode(Data(modified.utf8)) }
  }
}

@Test func requiredNullableRejectsMissingKeysWithoutTheShapeValidator() throws {
  let source = String(decoding: try modelFixture(), as: UTF8.self)
  let missing = source.replacingOccurrences(of: #""answer": null,"#, with: "")
  #expect(throws: (any Error).self) {
    try JSONDecoder().decode(Exam.self, from: Data(missing.utf8))
  }
}

@Test func domainValidationChecksStructureReferencesAndNumericBoundaries() throws {
  let original = try modelExample()
  let changes: [(inout Exam) -> Void] = [
    { $0.id = "" },
    { $0.date = "2026-13" },
    { $0.date = "2026-07\n" },
    { $0.sources.removeValue(forKey: "audio") },
    { $0.sources["exam"] = "directory.pdf/" },
    { $0.sections.removeLast() },
    { $0.sections.swapAt(0, 1) },
    { $0.sections[0].title = "other" },
    { $0.sections[0].questionTypes[1].number = 1 },
    { $0.sections[0].questionTypes[0].questions[0].number = 0 },
    { $0.sections[0].questionTypes[0].questions[0].stem = [] },
    { $0.sections[0].questionTypes[0].questions[0].choices = [] },
    { $0.sections[0].questionTypes[0].questions[0].choices[1].number = 1 },
    { $0.sections[0].questionTypes[0].questions[0].answer = 99 },
    { $0.sections[0].questionTypes[0].questions[0].passageID = "missing" },
    { $0.sections[0].questionTypes[0].questions[0].source.file = "audio" },
    { $0.sections[0].questionTypes[0].questions[0].source.page = 0 },
    {
      $0.sections[0].questionTypes[0].questions[0].audioSegment = AudioSegment(
        startSeconds: -1, endSeconds: 2)
    },
    {
      $0.sections[0].questionTypes[0].questions[0].audioSegment = AudioSegment(
        startSeconds: 2, endSeconds: 2)
    },
    {
      $0.sections[0].questionTypes[0].questions[0].audioSegment = AudioSegment(
        startSeconds: .nan, endSeconds: 2)
    },
    {
      $0.sections[0].questionTypes[0].questions[0].audioSegment = AudioSegment(
        startSeconds: 0, endSeconds: .infinity)
    },
  ]
  for change in changes {
    var exam = original
    change(&exam)
    #expect(throws: (any Error).self) { try exam.validate() }
  }
  var exam = original
  var repeated = exam.sections[0].questionTypes[0].questions[0]
  repeated.number = 2
  exam.sections[0].questionTypes[0].questions.append(repeated)
  #expect(throws: (any Error).self) { try exam.validate() }
}

@Test func validReferencesKeepNonConsecutiveChoicesAndAllowUnfilledGroups() throws {
  var exam = try modelExample()
  exam.sources["reading"] = "reading.PDF"
  exam.passages = [
    Passage(
      id: "p1", content: [TextSpan(text: "文章")],
      sourceRefs: [SourceRef(file: "reading", page: 999)], reviewStatus: .verified)
  ]
  exam.sections[0].questionTypes[0].questions[0].passageID = "p1"
  exam.sections[0].questionTypes[0].questions[0].choices = [
    Choice(number: 2, text: "A"), Choice(number: 7, text: "B"),
  ]
  exam.sections[0].questionTypes[0].questions[0].answer = 7
  exam.sections[0].questionTypes[0].questions[0].audioSegment = AudioSegment(
    startSeconds: 0, endSeconds: 100000)
  try exam.validate()
  var repeated = exam.sections[0].questionTypes[0].questions[0]
  repeated.id = "different-question"
  exam.sections[0].questionTypes[1].questions = [repeated]
  try exam.validate()  // 小题编号可以在不同题组重复。
  exam.passages.append(exam.passages[0])
  #expect(throws: (any Error).self) { try exam.validate() }
}

@Test func publicDTOsEncodeExplicitNullAndOmitPrivateSourceAndAnswerFields() throws {
  let question = PracticeQuestion(
    id: "q1", number: 1, sectionID: .reading, questionTypeNumber: 1,
    stem: [TextSpan(text: "题干")], choices: [Choice(number: 1, text: "选项")], reviewStatus: .pending)
  let data = try JSONEncoder().encode(question)
  let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
  for key in ["passage", "passage_id", "audio_segment", "instruction", "question_type"] {
    #expect(object[key] is NSNull)
  }
  for key in ["answer", "explanation", "source", "sources"] { #expect(object[key] == nil) }
  let result = try JSONEncoder().encode(
    AnswerResult(examID: "exam", questionID: "q1", choiceNumber: 1, correct: true, answer: 1))
  let resultObject = try #require(JSONSerialization.jsonObject(with: result) as? [String: Any])
  #expect(resultObject["explanation"] is NSNull)
}
