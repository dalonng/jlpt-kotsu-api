import Foundation

/// RequiredNullable 区分 JSON 字段缺失与显式 null，编码 nil 时仍保留字段。
@propertyWrapper
struct RequiredNullable<Value: Codable & Sendable>: Codable, Sendable {
  /// 字段提供的值；nil 表示显式空值，不意味着可省略该 JSON 键。
  var wrappedValue: Value?

  init(wrappedValue: Value?) { self.wrappedValue = wrappedValue }

  init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()
    wrappedValue = container.decodeNil() ? nil : try container.decode(Value.self)
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    if let wrappedValue { try container.encode(wrappedValue) } else { try container.encodeNil() }
  }
}
