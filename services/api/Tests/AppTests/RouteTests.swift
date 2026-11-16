import Foundation
import HTTPTypes
import Testing
import Vapor
import VaporTesting

@testable import App

private let routeExamPath = "/v1/exams/jlpt-n2-2026-07"
private let routeQuestionPath = routeExamPath + "/questions/language_knowledge-1-1"

@Suite("HTTP contract")
struct RouteTests {
  private func fixtureCatalog(verified: Bool) throws -> ExamCatalog {
    let url = try #require(
      Bundle.module.url(forResource: "example", withExtension: "json", subdirectory: "Fixtures"))
    var exam = try ExamDecoder.decode(Data(contentsOf: url))
    exam.sections[0].questionTypes[0].questions[0].answer = 2
    exam.sections[0].questionTypes[0].questions[0].explanation = "private answer explanation"
    exam.sections[0].questionTypes[0].questions[0].passageID = "reading-passage"
    if verified { exam.sections[0].questionTypes[0].questions[0].reviewStatus = .verified }
    exam.passages = [
      Passage(
        id: "reading-passage", content: [TextSpan(text: "Shared passage")],
        sourceRefs: [SourceRef(file: "exam", page: 1)], reviewStatus: .verified
      )
    ]
    return try ExamCatalog(repository: MemoryExamRepository(exams: [exam]))
  }

  private func withRoutes(
    verified: Bool = true,
    _ body: (any TestClient) async throws -> Void
  ) async throws {
    let catalog = try fixtureCatalog(verified: verified)
    try await withApp { app in
      try await routes(app, catalog: catalog)
      try await app.testing { client in try await body(client) }
    }
  }

  private func data(_ response: ClientResponse) async throws -> Data {
    var body = response.body
    return try await body.collect() ?? Data()
  }

  private func requireError(_ response: ClientResponse, status: Int, code: String) async throws {
    #expect(response.status.code == status)
    #expect(response.headers[.contentType] == "application/json; charset=utf-8")
    let value = try JSONDecoder().decode(ErrorResponse.self, from: await data(response))
    #expect(value.error.code == code)
    #expect(!value.error.message.isEmpty)
  }

  private func assertNoPrivateFields(_ bytes: Data) throws {
    let value = try JSONSerialization.jsonObject(with: bytes)
    func inspect(_ value: Any) {
      if let object = value as? [String: Any] {
        for (key, child) in object {
          #expect(!["answer", "explanation", "sources", "source", "source_refs"].contains(key))
          inspect(child)
        }
      } else if let items = value as? [Any] {
        for item in items { inspect(item) }
      }
    }
    inspect(value)
    #expect(!String(decoding: bytes, as: UTF8.self).contains("private answer explanation"))
  }

  private func post(
    _ client: any TestClient, path: String = routeQuestionPath + "/answers", body: String,
    contentType: String? = "application/json"
  ) async throws -> ClientResponse {
    var headers: HTTPFields = [:]
    headers[.contentType] = contentType
    return try await client.send(
      ClientRequest(
        method: .post, url: URI(string: path), headers: headers, body: .init(string: body)))
  }

  @Test("Health aliases, HEAD, unknown routes and method errors")
  func healthAndRouting() async throws {
    try await withRoutes { client in
      for path in ["/health", "/healthz"] {
        let response = try await client.get(URI(string: path))
        #expect(response.status == .ok)
        let value = try JSONDecoder().decode(HealthResponse.self, from: await data(response))
        #expect(value.status == "ok")
      }
      for path in [
        "/healthz", "/v1/exams", routeExamPath, routeExamPath + "/sections",
        routeExamPath + "/questions", routeQuestionPath,
      ] {
        let head = try await client.send(.head, to: URI(string: path))
        #expect(head.status == .ok)
        #expect(try await data(head).isEmpty)
        let rejected = try await post(client, path: path, body: "")
        try await requireError(rejected, status: 405, code: "method_not_allowed")
        #expect(rejected.headers[.allow] == "GET, HEAD")
      }
      let rejected = try await client.get(URI(string: routeQuestionPath + "/answers"))
      try await requireError(rejected, status: 405, code: "method_not_allowed")
      #expect(rejected.headers[.allow] == "POST")
      for path in ["/missing", "/healthz/extra"] {
        try await requireError(client.get(URI(string: path)), status: 404, code: "not_found")
      }
    }
  }

  @Test("Exam metadata, empty arrays and exact filters")
  func examQueries() async throws {
    try await withRoutes { client in
      for (query, count) in [
        ("", 1), ("?level=N2&date=2026-07", 1), ("?level=N1", 0), ("?date=2025-07", 0),
      ] {
        let response = try await client.get(URI(string: "/v1/exams" + query))
        let value = try JSONDecoder().decode(
          ItemsResponse<ExamSummary>.self, from: await data(response))
        #expect(response.status == .ok)
        #expect(value.items.count == count)
      }
      let metadata = try await client.get(URI(string: routeExamPath))
      let object = try JSONSerialization.jsonObject(with: await data(metadata)) as? [String: String]
      #expect(object == ["id": "jlpt-n2-2026-07", "level": "N2", "date": "2026-07"])
      let sections = try await client.get(URI(string: routeExamPath + "/sections"))
      let value = try JSONDecoder().decode(
        ItemsResponse<SectionSummary>.self, from: await data(sections))
      #expect(value.items.count == 3)
      #expect(value.items[0].questionTypes.count == 9)
      #expect(value.items[0].questionTypes[0].questionCount == 1)
      #expect(value.items[1].questionTypes.isEmpty)
      for suffix in ["", "/sections", "/questions", "/questions/missing"] {
        try await requireError(
          client.get(URI(string: "/v1/exams/missing" + suffix)), status: 404, code: "exam_not_found"
        )
      }
      for query in ["?level=N2&level=N1", "?date=2026-07&date=2025-07"] {
        try await requireError(
          client.get(URI(string: "/v1/exams" + query)), status: 400, code: "invalid_filter")
      }
    }
    let empty = try ExamCatalog(repository: MemoryExamRepository(exams: []))
    try await withApp { app in
      try await routes(app, catalog: empty)
      try await app.testing { client in
        let response = try await client.get("/v1/exams")
        #expect(String(decoding: try await data(response), as: UTF8.self) == "{\"items\":[]}")
      }
    }
  }

  @Test("Question projections preserve content and hide private fields")
  func questionQueries() async throws {
    try await withRoutes { client in
      for (query, count) in [
        ("", 1), ("?section=language_knowledge&question_type=1", 1), ("?section=reading", 0),
        ("?section=listening", 0), ("?question_type=999", 0),
      ] {
        let response = try await client.get(URI(string: routeExamPath + "/questions" + query))
        let bytes = try await data(response)
        let value = try JSONDecoder().decode(ItemsResponse<PracticeQuestion>.self, from: bytes)
        #expect(response.status == .ok)
        #expect(value.items.count == count)
        try assertNoPrivateFields(bytes)
      }
      let response = try await client.get(URI(string: routeQuestionPath))
      let bytes = try await data(response)
      let value = try JSONDecoder().decode(PracticeQuestion.self, from: bytes)
      #expect(value.passage?.id == "reading-passage")
      #expect(value.choices.count == 4)
      #expect(value.stem[1].underline)
      try assertNoPrivateFields(bytes)
      for query in [
        "?section=invalid", "?question_type=0", "?question_type=-1", "?question_type=1.5",
        "?question_type=kanji_reading", "?section=reading&section=listening",
        "?question_type=1&question_type=2",
      ] {
        try await requireError(
          client.get(URI(string: routeExamPath + "/questions" + query)), status: 400,
          code: "invalid_filter")
      }
      try await requireError(
        client.get(URI(string: routeExamPath + "/questions/missing")), status: 404,
        code: "question_not_found")
    }
  }

  @Test("Verified grading, wrong answers and unavailable keys")
  func grading() async throws {
    try await withRoutes { client in
      for (body, correct) in [("{\"choice_number\":2}", true), ("{\"choice_number\":1}", false)] {
        let response = try await post(
          client, body: body, contentType: "application/json; charset=utf-8")
        #expect(response.status == .ok)
        let result = try JSONDecoder().decode(AnswerResult.self, from: await data(response))
        #expect(result.correct == correct)
        #expect(result.answer == 2)
        #expect(result.explanation == "private answer explanation")
      }
      try await requireError(
        post(client, body: "{\"choice_number\":99}"), status: 400, code: "invalid_choice")
      try await requireError(
        post(
          client, path: routeExamPath + "/questions/missing/answers", body: "{\"choice_number\":1}"),
        status: 404, code: "question_not_found")
    }
    try await withRoutes(verified: false) { client in
      try await requireError(
        post(client, body: "{\"choice_number\":1}"), status: 409, code: "answer_unavailable")
    }
  }

  @Test("Strict JSON, media type and 64 KiB limit")
  func answerValidation() async throws {
    try await withRoutes { client in
      let invalid = [
        "", "{}", "null", "[]", "1", "{\"choice_number\":null}", "{\"choice_number\":0}",
        "{\"choice_number\":-1}", "{\"choice_number\":1.0}", "{\"choice_number\":1e0}",
        "{\"choice_number\":1.5}", "{\"choice_number\":\"1\"}", "{\"choice_number\":true}",
        "{\"choice_number\":999999999999999999999}", "{\"choice_number\":1,\"extra\":true}",
        "{\"choice_number\":1,\"choice_number\":2}", "{\"choice_number\":1} {}",
        "{\"choice_number\":1} garbage", "{\"choice_number\":1",
      ]
      for body in invalid {
        try await requireError(post(client, body: body), status: 400, code: "invalid_request")
      }
      for type in [nil, "text/plain", "application/xml", "application/json;invalid", "*/*"]
        as [String?]
      {
        try await requireError(
          post(client, body: "{\"choice_number\":1}", contentType: type), status: 415,
          code: "unsupported_media_type")
      }
      let largePrefix = String(repeating: " ", count: 64 * 1024) + "{\"choice_number\":1}"
      let largeSuffix = "{\"choice_number\":1}" + String(repeating: " ", count: 64 * 1024)
      for body in [largePrefix, largeSuffix] {
        try await requireError(post(client, body: body), status: 413, code: "payload_too_large")
      }
    }
  }
}
