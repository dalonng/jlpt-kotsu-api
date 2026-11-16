/// ConfigurationError 描述启动配置或题库加载失败的原因。
struct ConfigurationError: Error, CustomStringConvertible, Sendable {
  let description: String
  init(_ description: String) { self.description = description }
}
