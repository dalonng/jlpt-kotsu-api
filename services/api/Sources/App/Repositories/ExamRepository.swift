/// ExamRepository 只提供领域数据，传输层的公开字段转换由业务服务负责。
protocol ExamRepository: Sendable {
  func list() throws -> [Exam]
  func find(_ id: String) throws -> Exam
}
