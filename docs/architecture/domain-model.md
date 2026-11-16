# 领域模型分析

本文整理当前 JLPT 题库的领域对象、关系与业务约束，并说明其在 Vapor 5 后端中的落地情况。需求目标见 [产品概述](../requirements/product-overview.md)，HTTP 调用契约见 [OpenAPI](../../services/api/api/openapi.yaml)。

## 分析依据与维护方式

原始分析与 TypeSpec 工程已迁入本仓库，后续直接维护以下本地文件：

| 本仓库来源 | 用途 |
| --- | --- |
| [逻辑模型](overview.md) | 对象关系与跨记录约束 |
| [结构化指南](../guides/structuring.md) | 原卷整理流程与内容核对约定 |
| [试卷定义](../../packages/shared/jlpt-spec/src/modules/exams/) | 试卷、分类、题组、小题与文章的 TypeSpec 定义 |
| [来源定义](../../packages/shared/jlpt-spec/src/modules/materials/) | 来源引用与音频区间定义 |
| [通用定义](../../packages/shared/jlpt-spec/src/common/) | 复核状态、正整数和非负秒数 |
| [JSON 示例](../../data/exams/2026-07/n2-exam.example.json) | 占位数据示例，不是转录真题 |

本文是本仓库的模型说明；Swift 类型为手写实现，当前没有从 TypeSpec 自动生成或同步。原始模型变更时，需要一起检查本文、Swift 模型、校验逻辑和公开接口。本文描述领域与当前实现，不等同于尚未设计的数据库表结构。

## 模型结论

以一份 `Exam` 为数据整体：试卷包含三大分类，每个分类包含题组，每个题组包含小题。阅读文章单独保存在试卷内，由多道题引用；来源资料和音频位置作为内容追溯信息保存。

```text
Exam 试卷
├── sources 来源文件映射
├── passages 阅读文章
└── sections 固定三分类
    └── question_types 原卷「問題」题组
        └── questions 小题
            ├── stem 题干片段
            ├── choices 选项
            ├── passage_id → 本卷阅读文章
            ├── source → 来源文件键与页码
            └── audio_segment 音频起止秒数，可为 null
```

`QuestionType` 对应原卷的一个「問題」题组，不是三大分类。`Question` 才是学习者逐道作答的小题。

## 对象与字段

表中列出完整字段名；可空与可省略规则见后文。

| 对象 | 领域含义 | 字段 |
| --- | --- | --- |
| `Exam` | 一份考试试卷 | `schema_version`、`id`、`level`、`date`、`sources`、`passages`、`sections` |
| `Section` | 试卷中的固定分类 | `id`、`title`、`question_types` |
| `QuestionType` | 原卷「問題」题组 | `number`、`type`、`instruction`、`questions` |
| `Question` | 一道小题 | `id`、`number`、`stem`、`choices`、`answer`、`explanation`、`passage_id`、`audio_segment`、`source`、`review_status` |
| `Choice` | 一个原卷选项 | `number`、`text` |
| `TextSpan` | 保留顺序和下划线的文本片段 | `text`、`underline` |
| `Passage` | 可被多题共用的文章 | `id`、`title`、`content`、`source_refs`、`review_status` |
| `SourceRef` | PDF 内容位置 | `file`、`page` |
| `AudioSegment` | 相对于本卷音频开头的区间 | `start_seconds`、`end_seconds` |

`sources` 是字符串键到文件路径的映射，必须包含 `exam`、`answers`、`audio`，允许增加其他来源键；不另设来源记录数组。路径语义相对于试卷 JSON 所在目录，当前后端只保存并校验引用，不打开或分发这些媒体文件。

## 关系与数量

| 关系 | 数量与约束 |
| --- | --- |
| 试卷 → 分类 | 恰好 3 个，顺序与标题固定 |
| 分类 → 题组 | 0 到多个；未录入时使用空数组 |
| 题组 → 小题 | 0 到多个；保留原卷顺序 |
| 小题 → 题干片段、选项 | 两者均至少 1 项；不强制四选一 |
| 试卷 → 文章 | 0 到多个；文章不随每道题重复保存 |
| 小题 → 文章 | 0 或 1 篇，只能引用本卷文章；同篇文章可被多题引用 |
| 文章 → 文本片段、来源引用 | 两者均至少 1 项，支持跨页文章 |
| 小题 → PDF 来源 | 恰好 1 个，文件键必须存在且指向 PDF |
| 小题 → 音频区间 | 0 或 1 个，相对于 `sources.audio` |

## 分类与状态

`sections` 按以下顺序保存，每类恰好一次，标题也必须一致：

| 顺序 | `SectionID` | 标题 |
| --- | --- | --- |
| 1 | `language_knowledge` | 言語知識（文字・語彙・文法） |
| 2 | `reading` | 読解 |
| 3 | `listening` | 聴解 |

`ReviewStatus` 仅有 `pending`（待复核）与 `verified`（已复核），用于小题和文章。复核由内容维护流程完成，提交答案不会改变状态。字段值不会证明内容已经经过人工核对，正式内容仍需对应的复核流程。

## 字段存在性

所有字段都必须出现，只有 `TextSpan.underline` 可以省略，省略时按 `false` 处理。

以下字段必须出现，但允许值为 `null`：

- `QuestionType.type`、`QuestionType.instruction`。
- `Question.answer`、`Question.explanation`、`Question.passage_id`、`Question.audio_segment`。
- `Passage.title`。

`null` 表示尚无已提供的值；`[]` 表示当前列表没有条目。数组不能为 `null`，空列表也不证明原卷没有相应内容。不能用默认答案填补尚未核对的数据。

## 标识、编号与数据约束

| 项目 | 规则 |
| --- | --- |
| `Exam.id` | 加载的题库内唯一；当前实现要求非空 |
| `Question.id`、`Passage.id` | 分别在所属试卷内唯一且非空；跨试卷引用时同时携带试卷 ID |
| `QuestionType.number` | 正整数，在所属分类内唯一 |
| `Question.number` | 正整数，在所属题组内唯一 |
| `Choice.number` | 正整数，在所属小题内唯一；保留原始编号，不要求连续 |
| `answer` | 非 null 时必须是本题已有选项的编号，不是数组下标 |
| `passage_id` | 非 null 时必须引用本卷已有文章 |
| `date` | `YYYY-MM`，月份为 01～12 |
| `schema_version`、`level` | 当前是非空字符串，不限定格式版本枚举或 N1～N5 枚举 |
| `SourceRef.file`、`page` | 引用来源映射中的 PDF 键；页码为从 1 开始的正整数 |
| 音频区间 | 有限数值，满足 `0 <= start_seconds < end_seconds` |

试卷与来源路径、来源键也要求非空。文本内容按原文保留，不推测缺失题干、答案或解析。N2 示例预留的問題1～9不作为所有级别和未完成试卷的通用数量约束。

导入时还拒绝缺失字段、错误类型、未知字段、重复 JSON 键和尾随 JSON。PDF 页码上限与音频总时长上限需要媒体元数据，当前程序尚不验证。

## 领域数据与公开接口的区别

内部题库保存答案、解析和来源，用于校验与判分；公开读取接口使用单独的数据结构：

| 公开对象 | 返回内容 |
| --- | --- |
| `ExamSummary` | 仅试卷 ID、级别和年月 |
| `SectionSummary` | 分类、题组说明和题目数量 |
| 练习题目 | 题干、选项、所属分类与题组、关联文章、音频区间和复核状态 |
| `AnswerResult` | 提交选项、正误、正确选项和已有解析 |

读取响应不包含答案、解析或内部来源字段。判分要求小题为 `verified` 且答案非 null，否则返回 `409 answer_unavailable`。这是当前服务的判分规则；领域模型本身允许待复核题目已填入待核对的答案。

`AnswerResult` 是一次请求的结果，不是持久化答题记录。当前没有用户、练习会话、作答历史或错题模型。

## 代码对应

| 实现 | 职责 |
| --- | --- |
| [Models/Domain](../../services/api/Sources/App/Models/Domain/) | Swift 领域模型与枚举，每模型独立文件，含中文字段注释 |
| [Models/DTO](../../services/api/Sources/App/Models/DTO/) | 公开摘要、PracticeQuestion、PracticePassage 与判分响应 |
| [Validation/ExamDecoder.swift](../../services/api/Sources/App/Validation/ExamDecoder.swift)、[StrictJSON.swift](../../services/api/Sources/App/Validation/StrictJSON.swift) | 严格 JSON 解码、字段存在性、重复键与类型校验 |
| [Validation/Exam+Validation.swift](../../services/api/Sources/App/Validation/Exam+Validation.swift) | 领域约束与引用一致性校验 |
| [Validation/RequiredNullable.swift](../../services/api/Sources/App/Validation/RequiredNullable.swift) | 区分缺失字段与 null，保证 nil 编码为显式 null |
| [Repositories](../../services/api/Sources/App/Repositories/) | 仓库协议、文件加载与不可变快照 |
| [Services/ExamCatalog.swift](../../services/api/Sources/App/Services/ExamCatalog.swift) | 查询、公开投影与判分 |
| [configure.swift](../../services/api/Sources/App/configure.swift) | Vapor 5 组装与服务生命周期 |

Swift 属性使用 camelCase，`CodingKeys` 保持原有 snake_case JSON。Swift 模块内的 DTO 使用 `PracticeQuestion`、`PracticePassage` 区分同名领域模型；公开接口字段保持不变。所有值类型显式符合 `Sendable`，不默认隔离到 MainActor。

## 尚未建模的内容

图片与图表资源、听力原文、答案及解析的独立来源位置、用户与学习记录，以及题库编辑和发布流程，均需要在对应需求确认后进一步分析。现有 `review_status` 不代表已经建立完整的审核历史模型。
