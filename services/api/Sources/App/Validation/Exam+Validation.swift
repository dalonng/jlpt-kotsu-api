import Foundation

extension Exam {
  /// validate 检查固定分类、编号唯一性、答案与引用，不检查实际 PDF 页数或音频时长。
  func validate() throws {
    guard !schemaVersion.trimmed.isEmpty, !id.trimmed.isEmpty, !level.trimmed.isEmpty else {
      throw ModelValidationError("试卷 schema_version、id、level 必须非空")
    }
    guard date.range(of: #"^[0-9]{4}-(0[1-9]|1[0-2])\z"#, options: .regularExpression) != nil else {
      throw ModelValidationError("exam.date：必须为 YYYY-MM")
    }
    for key in ["exam", "answers", "audio"] {
      guard let path = sources[key], !path.trimmed.isEmpty else {
        throw ModelValidationError("exam.sources.\(key)：缺少非空路径")
      }
    }
    guard sources.allSatisfy({ !$0.key.trimmed.isEmpty && !$0.value.trimmed.isEmpty }) else {
      throw ModelValidationError("来源键与路径必须非空")
    }
    var passageIDs = Set<String>()
    for passage in passages {
      guard !passage.id.trimmed.isEmpty, passageIDs.insert(passage.id).inserted else {
        throw ModelValidationError("文章 ID 必须非空且在卷内唯一")
      }
      guard !passage.content.isEmpty, !passage.sourceRefs.isEmpty else {
        throw ModelValidationError("文章 content 和 source_refs 必须非空")
      }
      for reference in passage.sourceRefs { try validate(reference) }
    }
    guard sections.count == SectionID.allCases.count else {
      throw ModelValidationError("试卷必须恰好包含三大分类")
    }
    var questionIDs = Set<String>()
    for (section, expected) in zip(sections, SectionID.allCases) {
      guard section.id == expected, section.title == expected.title else {
        throw ModelValidationError("分类顺序或标题错误，应为 \(expected.rawValue) / \(expected.title)")
      }
      var groupNumbers = Set<Int>()
      for group in section.questionTypes {
        guard group.number > 0, groupNumbers.insert(group.number).inserted else {
          throw ModelValidationError("大题编号必须为所属分类内唯一的正整数")
        }
        var questionNumbers = Set<Int>()
        for question in group.questions {
          guard !question.id.trimmed.isEmpty, questionIDs.insert(question.id).inserted else {
            throw ModelValidationError("小题 ID 必须非空且在卷内唯一")
          }
          guard question.number > 0, questionNumbers.insert(question.number).inserted else {
            throw ModelValidationError("小题编号必须为所属题组内唯一的正整数")
          }
          guard !question.stem.isEmpty, !question.choices.isEmpty else {
            throw ModelValidationError("题干与选项必须至少一项")
          }
          var choiceNumbers = Set<Int>()
          for choice in question.choices {
            guard choice.number > 0, choiceNumbers.insert(choice.number).inserted else {
              throw ModelValidationError("选项编号必须为题内唯一的正整数")
            }
          }
          if let answer = question.answer, !choiceNumbers.contains(answer) {
            throw ModelValidationError("答案必须引用本题已有选项编号")
          }
          if let passageID = question.passageID, !passageIDs.contains(passageID) {
            throw ModelValidationError("文章引用必须指向本卷已有文章")
          }
          try validate(question.source)
          if let audio = question.audioSegment {
            guard audio.startSeconds.isFinite, audio.endSeconds.isFinite,
              audio.startSeconds >= 0, audio.endSeconds > audio.startSeconds
            else {
              throw ModelValidationError("音频区间必须为有限数值且 0 <= start_seconds < end_seconds")
            }
          }
        }
      }
    }
  }

  private func validate(_ reference: SourceRef) throws {
    guard let path = sources[reference.file],
      path.split(separator: "/", omittingEmptySubsequences: false).last?.lowercased().hasSuffix(
        ".pdf") == true
    else {
      throw ModelValidationError("来源引用必须指向 sources 中已有的 PDF 键")
    }
    guard reference.page > 0 else { throw ModelValidationError("PDF 页码必须从 1 开始") }
  }
}

extension String {
  fileprivate var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
