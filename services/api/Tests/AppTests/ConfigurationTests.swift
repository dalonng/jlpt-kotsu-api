import Foundation
import Testing

@testable import App

@Test func configurationDefaultsAreIndependentOfTheProcessEnvironment() throws {
  let configuration = try APIConfiguration.load(environment: [:])
  #expect(configuration.hostname == "0.0.0.0")
  #expect(configuration.port == 8080)
  #expect(configuration.shutdownTimeout == .seconds(10))
  #expect(configuration.examFile.isEmpty)
  #expect(configuration.examDirectory.isEmpty)
}

@Test func configurationAcceptsExplicitIPv4IPv6AndSourceSettings() throws {
  let ipv4 = try APIConfiguration.load(environment: [
    "HTTP_ADDR": "127.0.0.1:9090",
    "SHUTDOWN_TIMEOUT": "500ms",
    "EXAM_FILE": "data/exam.json",
  ])
  #expect(ipv4.hostname == "127.0.0.1")
  #expect(ipv4.port == 9090)
  #expect(ipv4.shutdownTimeout == .milliseconds(500))
  #expect(ipv4.examFile == "data/exam.json")
  let ipv6 = try APIConfiguration.load(environment: [
    "HTTP_ADDR": "[::1]:8081", "EXAM_DIR": "data/exams",
  ])
  #expect(ipv6.hostname == "::1")
  #expect(ipv6.port == 8081)
  #expect(ipv6.examDirectory == "data/exams")
}

@Test(arguments: [
  "", "localhost", ":0", ":65536", ":abc", "::1:8080", "[::1]:0", "[::1]",
  "127.0.0.1:8080 trailing",
])
func configurationRejectsInvalidListeningAddresses(_ address: String) {
  #expect(throws: (any Error).self) {
    try APIConfiguration.load(environment: ["HTTP_ADDR": address])
  }
}

@Test func configurationRejectsConflictingExamSources() {
  #expect(throws: (any Error).self) {
    try APIConfiguration.load(environment: ["EXAM_FILE": "exam.json", "EXAM_DIR": "exams"])
  }
}

@Test func configurationKeepsDurationUnitsAndCompoundValues() throws {
  let cases: [String: Duration] = [
    "1ns": .nanoseconds(1), "9223372036854775807ns": .nanoseconds(Int64.max), "10s": .seconds(10),
    "1m30s": .seconds(90), "1h2m3s": .seconds(3723),
    ".5s": .milliseconds(500), "+1.5s": .milliseconds(1500), "1s500ms": .milliseconds(1500),
  ]
  for (input, expected) in cases {
    let configuration = try APIConfiguration.load(environment: ["SHUTDOWN_TIMEOUT": input])
    #expect(configuration.shutdownTimeout == expected)
  }
}

@Test(arguments: [
  "", "0s", "-1s", "bad", "1s trailing", "1s 2s", "1e2s", "NaN", "inf",
  "999999999999999999999999999h", "0.1ns", "9223372037s",
])
func configurationRejectsNonPositiveOrMalformedTimeouts(_ duration: String) {
  #expect(throws: (any Error).self) {
    try APIConfiguration.load(environment: ["SHUTDOWN_TIMEOUT": duration])
  }
}
