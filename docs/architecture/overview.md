# Architecture Overview

本项目通过 TypeSpec 定义 JLPT 试卷数据模型，编译生成 JSON Schema 和 OpenAPI，并将 Schema 转换为 Mermaid、PlantUML 类图。原始考试资料保留在 `data/exams/` 下的考试年月目录。

本文定义试卷结构化的逻辑模型，使用 Mermaid.js 类图表达对象、字段和关系。正式数据使用 JSON，字段使用英文，原文保留日文。

相关文档：[Glossary](../glossary.md)、[结构化方案](../guides/structuring.md)、[JSON 示例](../../data/exams/2026-07/n2-exam.example.json)。

模块边界见 [Packages](packages.md)，依赖关系见 [Dependencies](dependencies.md)，文档流水线见 [生成时序](../sequence/document-generation.md)。

## TypeSpec 类型

类型项目位于 [jlpt-spec](../../packages/shared/jlpt-spec/README.md)，统一入口为 [src/main.tsp](../../packages/shared/jlpt-spec/src/main.tsp)，入口模型为 `JLPT.Exams.Exam`。通用类型位于 `common`，来源资料与试卷领域分别位于 `modules/materials` 和 `modules/exams`。在项目根目录执行：

```sh
cd packages/shared/jlpt-spec
npm ci
npm run check
npm run build
```

`SectionId` 使用固定枚举，`Section` 为三种分类结构的联合类型。`Exam.sections` 使用三元素元组 `[LanguageKnowledgeSection, ReadingSection, ListeningSection]`，约束分类数量、顺序、ID 和标题。JSON 仍保存为数组。

类型同时约束正整数、年月格式、非空题干及选项列表、非负音频秒数，并区分可省略字段与值为 `null` 的必填字段。

跨记录约束仍需另行校验：ID 和题号唯一性、言語知識的問題1～問題9是否齐全、答案与选项对应、文章和来源引用有效性、PDF 页码上限，以及音频起止顺序和时长上限。TypeSpec 编译成功仅说明类型定义有效，不等于已校验 JSON 数据。

## 自动生成 Mermaid 和 PlantUML

在仓库根目录运行 `just doc`，即可编译 TypeSpec，生成 [openapi.yaml](../api/openapi.yaml)，并将 JSON Schema 转换为 [class-model.mermaid](../uml/class-model.mermaid) 和 [class-model.puml](../uml/class-model.puml)。共用转换逻辑位于 [schema-to-diagram.mjs](../../packages/shared/jlpt-spec/scripts/schema-to-diagram.mjs)，无需第三方图形 CLI。

运行 `just view` 后，打开 `http://127.0.0.1:8082/typespec-program.html` 可查看业务实体、来源与音频、完整类型三种关系图。前两种视角取自下方的逻辑模型图，业务实体视角精简字段以突出关系；完整类型视角由当前 Schema 生成。支持缩放、拖动和 SVG 下载，全部资源在本地打包。官方字段与命名空间详情保留在 [type-details.html](../viewer/type-details.html)。

生成的领域 OpenAPI 使用 3.1 格式，没有接口操作，`paths` 为空，模型位于 `components.schemas`。输出路径由 `packages/shared/jlpt-spec/tspconfig.yaml` 配置，`just doc` 会更新该文件。后端已实现的 HTTP 操作单独定义在 [服务契约](../../services/api/api/openapi.yaml)，不由该生成命令覆盖。

下方手写图用于解释逻辑模型；`class-model.mermaid` 和 `class-model.puml` 是从当前类型生成的完整结构图，后续通过 `just doc` 更新。命令输出两种图形源码，不渲染图片。

## 核心模型

```mermaid
classDiagram
    direction TB

    class Exam {
        +string schema_version
        +string id
        +string level
        +string date
        +Map sources
        +Passage[] passages
        +Section[] sections
    }

    class Section {
        +SectionId id
        +string title
        +QuestionType[] question_types
    }

    class QuestionType {
        +integer number
        +string type
        +string instruction
        +Question[] questions
    }

    class Question {
        +string id
        +integer number
        +TextSpan[] stem
        +Choice[] choices
        +integer answer
        +string explanation
        +string passage_id
        +AudioSegment audio_segment
        +SourceRef source
        +ReviewStatus review_status
    }

    class TextSpan {
        +string text
        +boolean underline
    }

    class Choice {
        +integer number
        +string text
    }

    class Passage {
        +string id
        +string title
        +TextSpan[] content
        +SourceRef[] source_refs
        +ReviewStatus review_status
    }

    class SectionId {
        <<enumeration>>
        language_knowledge
        reading
        listening
    }

    class ReviewStatus {
        <<enumeration>>
        pending
        verified
    }

    Exam "1" *-- "3" Section : sections
    Exam "1" *-- "0..*" Passage : passages
    Section "1" *-- "0..*" QuestionType : question_types
    QuestionType "1" *-- "0..*" Question : questions
    Question "1" *-- "1..*" TextSpan : stem
    Question "1" *-- "1..*" Choice : choices
    Passage "1" *-- "1..*" TextSpan : content
    Question "0..*" --> "0..1" Passage : passage_id
    Section --> SectionId : id
    Question --> ReviewStatus : review_status
    Passage --> ReviewStatus : review_status

    note for SectionId "Closed enum: exactly three values"
    note for Exam "sections: exactly one Section per SectionId"
```

组合关系表示对象随所属试卷或题目保存；`passage_id` 为引用，不重复存储文章。图中的 `0..*` 允许当前示例保留空题组，正式题库应填入原卷实际内容。

`Passage` 是对现有空 `passages` 列表的结构定义；当前示例尚未填入阅读文章。文章标题不存在时，`title` 为 `null`。

## 来源与音频模型

```mermaid
classDiagram
    direction LR

    class Exam {
        +Map sources
    }

    class SourceFile {
        +string key
        +string path
    }

    class SourceRef {
        +string file
        +integer page
    }

    class AudioSegment {
        +number start_seconds
        +number end_seconds
    }

    class Question {
        +SourceRef source
        +AudioSegment audio_segment
    }

    class Passage {
        +SourceRef[] source_refs
    }

    Exam "1" *-- "1..*" SourceFile : sources entries
    Question "1" *-- "1" SourceRef : source
    Passage "1" *-- "1..*" SourceRef : source_refs
    SourceRef "0..*" --> "1" SourceFile : file equals key
    Question "1" *-- "0..1" AudioSegment : audio_segment
    AudioSegment "0..*" --> "1" SourceFile : sources.audio
```

`SourceFile` 表示 `sources` 映射的一条逻辑记录，JSON 仍沿用键值形式，不增加 `SourceFile` 数组：

```json
{
  "sources": {
    "exam": "n2-exam.pdf",
    "answers": "n2-answers-explanations-listening-transcript.pdf",
    "audio": "n2-listening.mp3"
  }
}
```

`SourceRef.file` 保存映射键（例如 `exam`），`page` 为从 1 开始的 PDF 页码。路径相对于 JSON 文件所在目录。跨页阅读文章通过多个 `source_refs` 定位。

当前每份试卷关联一个 `sources.audio`，`audio_segment` 的起止秒数均相对于此音频开头。尚未核对时间点时，整个 `audio_segment` 为 `null`。

## 三大分类与编号

| Section ID | 标题 | 大题范围 |
| --- | --- | --- |
| `language_knowledge` | 言語知識（文字・語彙・文法） | 問題1～問題9 |
| `reading` | 読解 | 待原卷确认 |
| `listening` | 聴解 | 待原卷确认 |

`SectionId` 是封闭的固定枚举，仅允许 `language_knowledge`、`reading`、`listening` 三个值，不允许自定义值。

`sections` 必须且只能包含这三个枚举值对应的分类，每类恰好一次，按上表顺序保存。即使尚未录入题目，也保留对应分类并将 `question_types` 设为空数组。分类标题由枚举值固定映射为上表中的日文名称。

每个分类下，原卷的每个「問題」对应一个 `QuestionType`，其下包含多道 `Question`（小题）。例如言語知識下的問題1～問題9对应九个问题类型。`QuestionType.number` 保存「問題」编号，`QuestionType.type` 保存具体考查方式的英文标识；它不属于三大分类的 `SectionId` 枚举。

- `QuestionType.number`：原卷的大题编号，例如「問題1」的 `1`。
- `Question.number`：原卷小题编号，保留原值。
- `Choice.number`：原卷选项编号。
- `Question.id`：试卷内唯一标识，例如 `language_knowledge-1-1`。跨试卷引用时同时使用 `Exam.id`。

## 字段约束

| 字段或关系 | 约束 |
| --- | --- |
| `Exam.date` | 使用 `YYYY-MM`，表示考试年月 |
| `Section.id` | 固定枚举 `SectionId`：`language_knowledge`、`reading`、`listening`，不允许其他值 |
| `Section.title` | 与 `Section.id` 对应的固定日文标题 |
| `Exam.sections` | 长度必须为 3，按枚举约定顺序保存，每个枚举值恰好出现一次，不允许缺失、重复或额外分类 |
| `QuestionType.number` | 正整数，在所属分类内唯一；本卷言語知識包含 1～9 |
| `QuestionType.type`、`QuestionType.instruction` | 未提取时允许为 `null`；不猜测题型或说明 |
| `Question.id`、`Passage.id` | 各自在试卷内唯一 |
| `Question.stem` | 按原文顺序保存片段；下划线使用 `underline: true`，省略时视为 `false` |
| `Question.choices` | 保留实际选项数量及编号，不统一补成四项 |
| `Question.answer` | 为已有选项的 `number`；缺失或未经核对时为 `null` |
| `Question.explanation` | 缺失或未经核对时为 `null` |
| `Question.passage_id` | 指向当前试卷内的文章；无关联时为 `null` |
| `SourceRef.file` | 必须是 `Exam.sources` 中存在的键 |
| `SourceRef.page` | 正整数，不超过所引用 PDF 的总页数 |
| `AudioSegment` | `0 <= start_seconds < end_seconds`，结束位置不超过音频时长 |
| `review_status` | 仅使用 `pending` 或 `verified`；对照原资料确认后才可使用 `verified` |

`null` 表示未提供值，空数组表示当前未填入条目，两者都不能作为原卷没有内容的依据。示例中的题干和选项为占位内容，保持 `pending`。

## 后续扩展

以下内容尚未包含在当前 JSON 示例中，提取到相应资料时再补充字段及模型：

- 图片和图表：增加资源记录及题目、文章中的引用，保留其顺序和位置。
- 听力原文：增加 `transcript`，与音频及题目关联。
- 答案及解析来源：分别记录来源位置，不能复用题干页码代替答案页码。
- 排序题、填空题等：根据原卷补充结构，保留星号及填空位置。

本文件为逻辑模型设计，Mermaid 图不执行数据校验。TypeSpec 项目通过 JSON Schema emitter 生成结构约束；来源页码、引用、题号和答案一致性仍需另外检查。
