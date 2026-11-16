namespace JLPT.Materials;

using JLPT.Common;

/** 路径相对于试卷 JSON 所在目录；允许增加其他来源键。 */
model Sources extends Record<string> {
  exam: string;
  answers: string;
  audio: string;
}

model SourceRef {
  /** 必须引用 Exam.sources 中的 PDF 来源键。 */
  file: string;
  /** 从 1 开始，不超过来源 PDF 的总页数。 */
  page: PositiveInteger;
}

/** 相对于 sources.audio 开头的秒数。 */
model AudioSegment {
  start_seconds: Seconds;
  /** 必须大于 start_seconds，且不超过音频时长。 */
  end_seconds: Seconds;
}
