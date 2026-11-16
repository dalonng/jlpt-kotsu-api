import Foundation

/// SectionID 表示三大固定分类，试卷须按声明顺序各包含一次。
enum SectionID: String, Codable, Sendable, CaseIterable {
  /// 言語知識（文字・語彙・文法），包含文字、词汇和语法。
  case languageKnowledge = "language_knowledge"
  /// 読解，即阅读理解分类。
  case reading
  /// 聴解，即听力理解分类。
  case listening

  /// 与分类标识对应的固定日文标题。
  var title: String {
    switch self {
    case .languageKnowledge: "言語知識（文字・語彙・文法）"
    case .reading: "読解"
    case .listening: "聴解"
    }
  }
}
