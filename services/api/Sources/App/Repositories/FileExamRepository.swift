import Foundation

/// FileExamRepository 仅在应用启动前同步读取文件，运行期间使用不可变内存快照。
enum FileExamRepository {
  static func load(file: String = "", directory: String = "") throws -> MemoryExamRepository {
    guard file.isEmpty || directory.isEmpty else {
      throw ConfigurationError("EXAM_FILE and EXAM_DIR are mutually exclusive")
    }
    var paths: [String] = file.isEmpty ? [] : [file]
    if !directory.isEmpty {
      let root = URL(fileURLWithPath: directory, isDirectory: true)
      let entries = try FileManager.default.contentsOfDirectory(
        at: root, includingPropertiesForKeys: [.isDirectoryKey])
      paths = try entries.filter { url in
        guard url.pathExtension == "json" else { return false }
        let values = try url.resourceValues(forKeys: [.isDirectoryKey])
        return !(values.isDirectory ?? false)
      }.map(\.path).sorted()
      guard !paths.isEmpty else { throw ConfigurationError("EXAM_DIR contains no .json files") }
    }
    let exams = try paths.map { path in
      do { return try ExamDecoder.decode(Data(contentsOf: URL(fileURLWithPath: path))) } catch {
        throw ConfigurationError("load exam \(path): \(error)")
      }
    }
    return try MemoryExamRepository(exams: exams)
  }
}
