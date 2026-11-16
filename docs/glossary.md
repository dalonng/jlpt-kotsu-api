# Glossary

本术语表统一试卷结构化时使用的日文名称、中文含义及英文字段。字段名使用英文，试卷原文保留日文。

## 三大分类

`SectionId` 为固定枚举，仅包含下表三个值。`sections` 必须且只能包含这三类，每类恰好一次，按表中顺序保存；不得增加其他分类。未录入题目的分类仍保留，`question_types` 使用空数组。

| 日文名称 | 中文含义 | Section ID | 范围 |
| --- | --- | --- | --- |
| 言語知識（文字・語彙・文法） | 语言知识（文字、词汇、语法） | `language_knowledge` | 本卷的問題1～問題9 |
| 読解 | 阅读理解 | `reading` | 阅读文章及相关题目 |
| 聴解 | 听力理解 | `listening` | 听力题目及关联音频 |

「听解」在日文标题中统一写为「聴解」。読解及聴解的大题编号范围待确认，不根据言語知識的编号推断。

## 题目层级

结构层级为：试卷 → 分类（section）→ 问题类型（question type，对应原卷大题）→ 小题（question）→ 选项（choice）。阅读文章可由多道小题共同引用。

| 术语 | 英文 | 含义及字段 |
| --- | --- | --- |
| 试卷 | Exam | 一次考试的题目集合，包含级别、考试年月和来源资料 |
| 分类 | Section | 三大分类之一，保存在 `sections` |
| 問題／问题类型 | QuestionType | 原卷每个「問題」对应一个问题类型，保存在 `question_types` |
| 小题 | Question | 大题内需要单独作答的题目，保存在 `questions` |
| 类型标识 | Type code | 问题类型的英文标识，例如 `kanji_reading`，保存在 `question_types[].type` |
| 题组说明 | Instruction | 大题的作答要求，保存在 `instruction` |
| 题干 | Stem | 小题题面，保存在 `stem`，按顺序保存文本片段和格式 |
| 选项 | Choice | 可供选择的答案，保存在 `choices` |
| 正确答案 | Answer | 正确选项的原卷编号，保存在 `answer` |
| 解析 | Explanation | 答案解释，保存在 `explanation` |
| 阅读文章 | Passage | 独立保存于 `passages`，小题通过 `passage_id` 引用 |
| 听力原文 | Transcript | 音频的文字内容，后续可增加 `transcript` 字段 |
| 音频区间 | Audio segment | 小题对应的音频起止位置，保存在 `audio_segment` |

「問題1～問題9」指九个大题，对应 `question_types[].number` 的 1～9，不是九道小题。小题编号保存在 `questions[].number`，保留原卷编号。

## 日文内容术语

| 日文 | 中文 | 英文表达 |
| --- | --- | --- |
| 文字 | 文字 | Characters |
| 語彙 | 词汇 | Vocabulary |
| 文法 | 语法 | Grammar |
| 漢字の読み | 汉字读音 | Kanji reading；示例题型 ID 为 `kanji_reading` |
| 下線 | 下划线 | Underline；文本片段使用 `underline: true` |
| 選択肢 | 选项 | Choice |
| 正解 | 正确答案 | Correct answer |
| 解説 | 解析 | Explanation |

上述术语用于命名；除已确认的大题归属外，具体题型仍需对照原卷提取。

## 数据与来源字段

| 字段 | 含义 | 约定 |
| --- | --- | --- |
| `schema_version` | 数据格式版本 | 结构发生变化时用于区分版本 |
| `id` | 唯一标识 | 与原卷题号分开，避免不同部分编号冲突 |
| `level` | 考试级别 | 本卷为 `N2` |
| `date` | 考试年月 | 使用 `YYYY-MM` |
| `title` | 分类名称 | 使用约定的日文名称 |
| `number` | 原卷编号 | 根据所在层级分别表示大题、小题或选项编号 |
| `text` | 文本内容 | 原文保持原样，翻译与解释另行保存 |
| `sources` | 来源资料集合 | 路径相对于 JSON 文件所在目录 |
| `source` | 内容来源定位 | `file` 引用 `sources` 的键，`page` 为从 1 开始的 PDF 页码 |
| `start_seconds` | 音频开始位置 | 相对于来源音频开头的秒数 |
| `end_seconds` | 音频结束位置 | 相对于来源音频开头的秒数，大于开始位置 |
| `review_status` | 复核状态 | 取值见下表 |

## 状态与空值

| 值 | 含义 | 使用约定 |
| --- | --- | --- |
| `pending` | 待复核 | 尚未对照原资料确认，示例占位内容也使用此状态 |
| `verified` | 已复核 | 内容已经对照原资料确认 |
| `null` | 未提供值 | 内容缺失、尚未核对或无关联时使用，不代表答案已确认 |
| `[]` | 空列表 | 当前没有填入条目，不代表原卷没有相关题目 |

## 识别与校验

| 术语 | 含义 |
| --- | --- |
| OCR | 光学字符识别，将扫描图片中的文字转换为可处理文本 |
| 结构化 | 将文字、题组、选项和关联关系整理为明确字段 |
| JSON 示例 | 展示目标数据形状，可包含占位内容；不是正式题库 |
| JSON Schema | 可执行的数据结构约束，与 JSON 示例不同；由 `packages/shared/jlpt-spec` 编译生成 |
| 语法校验 | 确认 JSON 能解析，不代表题目、答案和结构正确 |
| 内容复核 | 对照原始 PDF、答案资料或音频确认内容正确 |

相关文件：[结构化方案](guides/structuring.md)、[JSON 示例](../data/exams/2026-07/n2-exam.example.json)。
