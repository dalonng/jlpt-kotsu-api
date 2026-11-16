import Foundation
import HTTPTypes
import Vapor

/// JSONResponse 将公开模型编码为稳定 JSON 响应，包含 null 字段的策略由模型定义。
enum JSONResponse {
  static func make<T: Encodable>(_ value: T, status: HTTPResponse.Status = .ok) throws -> Response {
    let data = try JSONEncoder().encode(value)
    return Response(
      status: status,
      headers: [.contentType: "application/json; charset=utf-8", .xContentTypeOptions: "nosniff"],
      body: .init(data: data)
    )
  }

  static func error(status: HTTPResponse.Status, code: String, message: String) throws -> Response {
    try make(ErrorResponse(error: ErrorDetail(code: code, message: message)), status: status)
  }
}
