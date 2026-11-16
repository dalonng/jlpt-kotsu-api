/// ModelValidationError 表示试卷结构或跨记录业务约束不成立。
struct ModelValidationError: Error, CustomStringConvertible, Sendable {
  /// description 说明失败字段或业务约束，供启动导入错误定位。
  let description: String
  init(_ description: String) { self.description = description }
}
