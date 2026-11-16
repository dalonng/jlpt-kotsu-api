import Foundation

/// StrictJSON 在 Foundation 解码前检查 JSON 词法，防止重复键被静默覆盖。
enum StrictJSON {
  /// Value 保留数字原始写法，让整数模型拒绝小数和指数形式。
  indirect enum Value: Sendable {
    case object([String: Value])
    case array([Value])
    case string(String)
    case number(String)
    case bool(Bool)
    case null
  }

  /// decode 读取唯一完整值，拒绝重复键、非法字符串、非法数字和尾随内容。
  static func decode(_ data: Data) throws -> Value {
    var parser = Parser(bytes: Array(data))
    let value = try parser.value(depth: 0)
    parser.whitespace()
    guard parser.index == parser.bytes.count else { throw InvalidJSON("存在尾随 JSON 内容") }
    return value
  }

  private struct Parser {
    let bytes: [UInt8]
    var index = 0

    mutating func whitespace() {
      while index < bytes.count, [9, 10, 13, 32].contains(bytes[index]) { index += 1 }
    }

    mutating func value(depth: Int) throws -> Value {
      guard depth < 512 else { throw InvalidJSON("JSON 嵌套层级过深") }
      whitespace()
      guard index < bytes.count else { throw InvalidJSON("缺少 JSON 值") }
      switch bytes[index] {
      case 123: return try object(depth: depth + 1)
      case 91: return try array(depth: depth + 1)
      case 34: return .string(try string())
      case 116:
        try literal("true")
        return .bool(true)
      case 102:
        try literal("false")
        return .bool(false)
      case 110:
        try literal("null")
        return .null
      case 45, 48...57: return try number()
      default: throw InvalidJSON("无效 JSON 值，字节位置 \(index)")
      }
    }

    mutating func object(depth: Int) throws -> Value {
      index += 1
      whitespace()
      var members: [String: Value] = [:]
      if take(125) { return .object(members) }
      while true {
        whitespace()
        guard index < bytes.count, bytes[index] == 34 else { throw InvalidJSON("对象键必须为字符串") }
        let key = try string()
        guard members[key] == nil else { throw InvalidJSON("重复 JSON 键：\(key)") }
        whitespace()
        guard take(58) else { throw InvalidJSON("对象键后缺少冒号") }
        members[key] = try value(depth: depth)
        whitespace()
        if take(125) { return .object(members) }
        guard take(44) else { throw InvalidJSON("对象成员间缺少逗号") }
      }
    }

    mutating func array(depth: Int) throws -> Value {
      index += 1
      whitespace()
      var members: [Value] = []
      if take(93) { return .array(members) }
      while true {
        members.append(try value(depth: depth))
        whitespace()
        if take(93) { return .array(members) }
        guard take(44) else { throw InvalidJSON("数组元素间缺少逗号") }
      }
    }

    mutating func string() throws -> String {
      let start = index
      index += 1
      while index < bytes.count {
        let byte = bytes[index]
        if byte == 34 {
          index += 1
          // JSONDecoder also verifies escapes, UTF-8 and surrogate pairs.
          return try JSONDecoder().decode(String.self, from: Data(bytes[start..<index]))
        }
        guard byte >= 32 else { throw InvalidJSON("字符串含未转义控制字符") }
        if byte == 92 { index += 1 }
        index += 1
      }
      throw InvalidJSON("字符串缺少结束引号")
    }

    mutating func number() throws -> Value {
      let start = index
      while index < bytes.count,
        [43, 45, 46, 69, 101].contains(bytes[index]) || (48...57).contains(bytes[index])
      {
        index += 1
      }
      let raw = String(decoding: bytes[start..<index], as: UTF8.self)
      let pattern = #"^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?$"#
      guard raw.range(of: pattern, options: .regularExpression) != nil else {
        throw InvalidJSON("数字写法无效")
      }
      return .number(raw)
    }

    mutating func literal(_ text: String) throws {
      let expected = Array(text.utf8)
      guard index + expected.count <= bytes.count,
        Array(bytes[index..<(index + expected.count)]) == expected
      else { throw InvalidJSON("无效 JSON 常量") }
      index += expected.count
    }

    mutating func take(_ byte: UInt8) -> Bool {
      guard index < bytes.count, bytes[index] == byte else { return false }
      index += 1
      return true
    }
  }
}

/// InvalidJSON 提供严格 JSON 语法失败原因，作为导入或请求校验错误。
struct InvalidJSON: Error, CustomStringConvertible, Sendable {
  /// description 是校验失败的说明，不含文件内容。
  let description: String
  init(_ description: String) { self.description = description }
}
