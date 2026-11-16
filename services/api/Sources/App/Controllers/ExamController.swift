import Foundation
import Vapor
import VaporMacros

/// ExamController 负责读取参数与组织公开响应，业务规则交由不可变题库服务执行。
@Controller
struct ExamController: Sendable {
  let catalog: ExamCatalog

  @GET
  func list(req: Request) throws -> Response {
    let query = try filters(req, names: ["level", "date"])
    let items = try catalog.list().filter { item in
      (query["level", default: ""].isEmpty || item.level == query["level"])
        && (query["date", default: ""].isEmpty || item.date == query["date"])
    }
    return try JSONResponse.make(ItemsResponse(items: items))
  }

  @GET(String.self)
  func find(req: Request, examID: String) throws -> Response {
    try JSONResponse.make(catalog.find(examID))
  }

  @GET(String.self, "sections")
  func sections(req: Request, examID: String) throws -> Response {
    try JSONResponse.make(ItemsResponse(items: catalog.sections(examID)))
  }

  @GET(String.self, "questions")
  func questions(req: Request, examID: String) throws -> Response {
    let query = try filters(req, names: ["section", "question_type"])
    let raw = query["question_type", default: ""]
    let number: Int
    if raw.isEmpty {
      number = 0
    } else {
      guard let parsed = Int(raw), parsed > 0 else { throw HTTPAPIError.invalidFilter }
      number = parsed
    }
    let filter = QuestionFilter(section: query["section", default: ""], questionType: number)
    return try JSONResponse.make(
      ItemsResponse(
        items: catalog.questions(examID, filter: filter)))
  }

  @GET(String.self, "questions", String.self)
  func question(req: Request, examID: String, questionID: String) throws -> Response {
    try JSONResponse.make(catalog.question(examID, questionID))
  }

  /// 按表单查询规则解码 + 和百分号转义，只限制已声明筛选参数的重复次数。
  private func filters(_ request: Request, names: Set<String>) throws -> [String: String] {
    guard let raw = request.url.query, !raw.isEmpty else { return [:] }
    var result: [String: String] = [:]
    for pair in raw.split(separator: "&") {
      let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
      guard
        let name = String(parts[0]).replacingOccurrences(of: "+", with: " ")
          .removingPercentEncoding,
        let value = (parts.count == 2 ? String(parts[1]) : "").replacingOccurrences(
          of: "+", with: " "
        ).removingPercentEncoding
      else { throw HTTPAPIError.invalidFilter }
      guard names.contains(name) else { continue }
      guard result[name] == nil else { throw HTTPAPIError.invalidFilter }
      result[name] = value
    }
    return result
  }
}
