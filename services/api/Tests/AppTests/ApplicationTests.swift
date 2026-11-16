import Testing
import VaporTesting

@testable import App

@Test func productionApplicationFactoryServesTheConfiguredAPI() async throws {
  let configuration = try APIConfiguration.load(environment: ["HTTP_ADDR": "127.0.0.1:9876"])
  let app = try await makeApplication(configuration: configuration)
  do {
    #expect(app.serverConfiguration.hostname == "127.0.0.1")
    #expect(app.serverConfiguration.port == 9876)
    try await app.testing { client in
      let health = try await client.get("/healthz")
      #expect(health.status.code == 200)
      var body = health.body
      let bytes = try await body.collect()
      #expect(bytes.map { String(decoding: $0, as: UTF8.self) } == "{\"status\":\"ok\"}")
    }
    try await app.shutdown()
  } catch {
    try? await app.shutdown()
    throw error
  }
}
