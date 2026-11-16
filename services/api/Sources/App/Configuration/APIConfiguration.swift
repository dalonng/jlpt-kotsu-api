import Foundation

/// APIConfiguration 是启动时读取并校验的进程配置，不自动读取 .env 文件。
struct APIConfiguration: Sendable {
  /// HTTP 监听主机；HTTP_ADDR 省略主机时监听所有 IPv4 网卡。
  let hostname: String
  /// HTTP 端口，范围为 1～65535。
  let port: Int
  /// 优雅退出的最长等待时间，超时后由 ServiceLifecycle 发起任务取消。
  let shutdownTimeout: Duration
  /// 单卷 JSON 路径，与 examDirectory 互斥。
  let examFile: String
  /// 多卷 JSON 目录，只读取直属 *.json 文件。
  let examDirectory: String

  static func load(environment: [String: String] = ProcessInfo.processInfo.environment) throws
    -> Self
  {
    let address = environment["HTTP_ADDR"] ?? ":8080"
    let pattern = #"^(?:\[([^\]]+)\]|([^:]*)):([0-9]+)$"#
    let regex = try NSRegularExpression(pattern: pattern)
    let range = NSRange(address.startIndex..., in: address)
    guard let match = regex.firstMatch(in: address, range: range), match.range == range,
      let portRange = Range(match.range(at: 3), in: address),
      let port = Int(address[portRange]), (1...65535).contains(port)
    else { throw ConfigurationError("HTTP_ADDR must be host:port with a port between 1 and 65535") }
    let hostRange = Range(
      match.range(at: match.range(at: 1).location == NSNotFound ? 2 : 1), in: address)!
    let host = String(address[hostRange])
    let file = environment["EXAM_FILE"] ?? ""
    let directory = environment["EXAM_DIR"] ?? ""
    guard file.isEmpty || directory.isEmpty else {
      throw ConfigurationError("EXAM_FILE and EXAM_DIR are mutually exclusive")
    }
    return Self(
      hostname: host.isEmpty ? "0.0.0.0" : host, port: port,
      shutdownTimeout: try parseDuration(environment["SHUTDOWN_TIMEOUT"] ?? "10s"),
      examFile: file, examDirectory: directory)
  }

  private static func parseDuration(_ source: String) throws -> Duration {
    let text = source.hasPrefix("+") ? String(source.dropFirst()) : source
    let regex = try NSRegularExpression(
      pattern: #"([0-9]+(?:\.[0-9]*)?|\.[0-9]+)(ns|us|µs|μs|ms|s|m|h)"#)
    let matches = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
    let factors: [String: Decimal] = [
      "ns": 1, "us": 1_000, "µs": 1_000, "μs": 1_000, "ms": 1_000_000,
      "s": 1_000_000_000, "m": 60_000_000_000, "h": 3_600_000_000_000,
    ]
    var consumed = 0
    var nanoseconds = Decimal.zero
    for match in matches {
      guard match.range.location == consumed,
        let valueRange = Range(match.range(at: 1), in: text),
        let unitRange = Range(match.range(at: 2), in: text),
        let value = Decimal(
          string: String(text[valueRange]), locale: Locale(identifier: "en_US_POSIX")),
        let factor = factors[String(text[unitRange])]
      else { throw ConfigurationError("SHUTDOWN_TIMEOUT must be a positive duration") }
      var component = value * factor
      var truncated = Decimal.zero
      NSDecimalRound(&truncated, &component, 0, .down)
      nanoseconds += truncated
      consumed += match.range.length
    }
    guard consumed == text.utf16.count, !nanoseconds.isNaN, nanoseconds >= 1,
      nanoseconds <= Decimal(Int64.max)
    else {
      throw ConfigurationError("SHUTDOWN_TIMEOUT must be a positive duration")
    }
    return .nanoseconds(NSDecimalNumber(decimal: nanoseconds).int64Value)
  }
}
