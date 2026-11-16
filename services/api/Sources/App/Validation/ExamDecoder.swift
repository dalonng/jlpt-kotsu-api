import Foundation

/// ExamDecoder 是试卷 JSON 的严格导入边界，不执行文件或媒体读取。
enum ExamDecoder {
  /// decode 校验唯一 JSON 值、精确字段、必填可空性与完整领域约束。
  static func decode(_ data: Data) throws -> Exam {
    try shape.validate(StrictJSON.decode(data), at: "exam")
    let exam = try JSONDecoder().decode(Exam.self, from: data)
    try exam.validate()
    return exam
  }

  // Shape and explicit CodingKeys intentionally retain exact snake_case keys.
  // New source fields must update the model, this import shape and TypeSpec together.
  private static let text: JSONShape = .object(
    ["text": .string, "underline": .boolean], optional: ["underline"])
  private static let source: JSONShape = .object(["file": .string, "page": .integer], optional: [])
  private static let audio: JSONShape = .object(
    ["start_seconds": .number, "end_seconds": .number], optional: [])
  private static let choice: JSONShape = .object(
    ["number": .integer, "text": .string], optional: [])
  private static let question: JSONShape = .object(
    [
      "id": .string, "number": .integer, "stem": .array(text), "choices": .array(choice),
      "answer": .nullable(.integer), "explanation": .nullable(.string),
      "passage_id": .nullable(.string),
      "audio_segment": .nullable(audio), "source": source, "review_status": .string,
    ], optional: [])
  private static let group: JSONShape = .object(
    [
      "number": .integer, "type": .nullable(.string), "instruction": .nullable(.string),
      "questions": .array(question),
    ], optional: [])
  private static let section: JSONShape = .object(
    [
      "id": .string, "title": .string, "question_types": .array(group),
    ], optional: [])
  private static let passage: JSONShape = .object(
    [
      "id": .string, "title": .nullable(.string), "content": .array(text),
      "source_refs": .array(source), "review_status": .string,
    ], optional: [])
  private static let shape: JSONShape = .object(
    [
      "schema_version": .string, "id": .string, "level": .string, "date": .string,
      "sources": .dictionary(.string), "passages": .array(passage), "sections": .array(section),
    ], optional: [])
}
