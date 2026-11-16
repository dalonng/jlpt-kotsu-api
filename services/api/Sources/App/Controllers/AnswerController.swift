import Foundation
import Vapor
import VaporMacros

/// AnswerController 验证严格单字段 JSON 请求，并调用无状态单题判分用例。
@Controller
struct AnswerController: Sendable {
  let catalog: ExamCatalog
  static let maxBodyBytes = 64 * 1024

  @POST(String.self, "questions", String.self, "answers")
  func answer(req: Request, examID: String, questionID: String) async throws -> Response {
    guard let media = req.headers.contentType,
      media.type.lowercased() == "application", media.subType.lowercased() == "json"
    else { throw HTTPAPIError.unsupportedMediaType }

    let data =
      try await req.body.collect(max: .specified(.init(value: Self.maxBodyBytes))) ?? Data()
    // Vapor 的已缓冲请求体不会因较小的 collect 限制再次被拒绝，故同时显式检查。
    guard data.count <= Self.maxBodyBytes else { throw HTTPAPIError.payloadTooLarge }
    let choice: Int
    do {
      guard case .object(let object) = try StrictJSON.decode(data), object.count == 1,
        case .number(let raw)? = object["choice_number"], let parsed = Int(raw), parsed > 0
      else { throw HTTPAPIError.invalidRequest }
      choice = parsed
    } catch {
      throw HTTPAPIError.invalidRequest
    }
    return try JSONResponse.make(
      catalog.checkAnswer(
        examID, questionID, choice: choice
      ))
  }
}
