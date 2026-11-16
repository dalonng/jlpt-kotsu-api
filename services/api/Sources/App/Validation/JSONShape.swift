import Foundation

/// JSONShape 定义导入边界的字段、可空性和词法类型约束。
indirect enum JSONShape: Sendable {
  case string
  case boolean
  case integer
  case number
  case nullable(JSONShape)
  case array(JSONShape)
  case object([String: JSONShape], optional: Set<String>)
  case dictionary(JSONShape)

  func validate(_ value: StrictJSON.Value, at path: String) throws {
    switch (self, value) {
    case (.string, .string), (.boolean, .bool): return
    case (.integer, .number(let raw)):
      guard Int(raw) != nil else { throw ModelValidationError("\(path)：必须为整数") }
    case (.number, .number(let raw)):
      guard let number = Double(raw), number.isFinite else {
        throw ModelValidationError("\(path)：必须为有限数值")
      }
    case (.nullable, .null): return
    case (.nullable(let inner), _): try inner.validate(value, at: path)
    case (.array(let inner), .array(let values)):
      for (index, child) in values.enumerated() {
        try inner.validate(child, at: "\(path)[\(index)]")
      }
    case (.object(let fields, let optional), .object(let members)):
      for key in members.keys where fields[key] == nil {
        throw ModelValidationError("\(path).\(key)：未知字段")
      }
      for (key, shape) in fields {
        guard let child = members[key] else {
          if optional.contains(key) { continue }
          throw ModelValidationError("\(path).\(key)：缺少必填字段")
        }
        try shape.validate(child, at: "\(path).\(key)")
      }
    case (.dictionary(let inner), .object(let members)):
      for (key, child) in members { try inner.validate(child, at: "\(path).\(key)") }
    default: throw ModelValidationError("\(path)：字段类型或 null 值不符合模型")
    }
  }
}
