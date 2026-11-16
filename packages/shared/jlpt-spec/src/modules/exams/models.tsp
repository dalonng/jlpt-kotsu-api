namespace JLPT.Exams;

using JLPT.Common;
using JLPT.Materials;
using JsonSchema;

@jsonSchema
model Exam {
  schema_version: string;
  id: string;
  level: string;
  date: ExamMonth;
  sources: Sources;
  passages: Passage[];

  /** 固定长度和顺序，每个分类恰好一次。 */
  sections: [LanguageKnowledgeSection, ReadingSection, ListeningSection];
}

/** 分类的公共结构。 */
model SectionBase {
  question_types: QuestionType[];
}

model LanguageKnowledgeSection extends SectionBase {
  id: SectionId.language_knowledge;
  title: "言語知識（文字・語彙・文法）";
}

model ReadingSection extends SectionBase {
  id: SectionId.reading;
  title: "読解";
}

model ListeningSection extends SectionBase {
  id: SectionId.listening;
  title: "聴解";
}

union Section {
  language_knowledge: LanguageKnowledgeSection,
  reading: ReadingSection,
  listening: ListeningSection,
}

/** 原卷每个「問題」对应一个问题类型，其下包含多道小题。 */
model QuestionType {
  number: PositiveInteger;
  type: string | null;
  instruction: string | null;
  questions: Question[];
}

model Question {
  id: string;
  number: PositiveInteger;
  @minItems(1)
  stem: TextSpan[];
  @minItems(1)
  choices: Choice[];
  /** 非空时须对应 choices 中的选项编号。 */
  answer: PositiveInteger | null;
  explanation: string | null;
  /** 非空时须引用本试卷内的 Passage.id。 */
  passage_id: string | null;
  audio_segment: AudioSegment | null;
  source: SourceRef;
  review_status: ReviewStatus;
}

model TextSpan {
  text: string;
  /** 缺省时按无下划线处理。 */
  underline?: boolean;
}

model Choice {
  number: PositiveInteger;
  text: string;
}

model Passage {
  id: string;
  title: string | null;
  @minItems(1)
  content: TextSpan[];
  @minItems(1)
  source_refs: SourceRef[];
  review_status: ReviewStatus;
}
