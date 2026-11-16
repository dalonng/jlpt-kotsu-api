import HTTPTypes
import Vapor

/// HTTPAPIError 描述传输层校验错误；领域用例错误由 APIError 表达。
enum HTTPAPIError: Error, Sendable {
  case invalidRequest
  case invalidFilter
  case unsupportedMediaType
  case payloadTooLarge

  var status: HTTPResponse.Status {
    switch self {
    case .invalidRequest, .invalidFilter: .badRequest
    case .unsupportedMediaType: .unsupportedMediaType
    case .payloadTooLarge: .contentTooLarge
    }
  }

  var code: String {
    switch self {
    case .invalidRequest: "invalid_request"
    case .invalidFilter: "invalid_filter"
    case .unsupportedMediaType: "unsupported_media_type"
    case .payloadTooLarge: "payload_too_large"
    }
  }

  var message: String {
    switch self {
    case .invalidRequest: "Body must contain only a positive integer choice_number"
    case .invalidFilter:
      "Filters must occur at most once and question_type must be a positive integer"
    case .unsupportedMediaType: "Content-Type must be application/json"
    case .payloadTooLarge: "Request body exceeds 64 KiB"
    }
  }
}
