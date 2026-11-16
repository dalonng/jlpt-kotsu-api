# 试卷资料

试卷资料按考试年月保存在 `exams/YYYY-MM/`，同份试卷的 JSON、PDF 与音频保存在同一目录。JSON 的来源文件路径相对于其所在目录。

## 当前资料

| 文件 | 用途 |
| --- | --- |
| [n2-exam.example.json](exams/2026-07/n2-exam.example.json) | 结构示例，题干和选项为占位内容，保持 `pending` |
| [n2-exam.pdf](exams/2026-07/n2-exam.pdf) | 原始试卷 |
| [n2-answers-explanations-listening-transcript.pdf](exams/2026-07/n2-answers-explanations-listening-transcript.pdf) | 答案、解析与听力原文资料 |
| [n2-listening.mp3](exams/2026-07/n2-listening.mp3) | 听力音频 |

以上资料已复制进本仓库。示例 JSON 不代表已经完成转录；正式使用前，仍需按 [结构化指南](../docs/guides/structuring.md) 提取与人工复核。

在仓库根目录执行 `just api-example` 可验证示例加载；待复核题目提交作答时返回 `409 answer_unavailable`。后端目前不提供 PDF 或音频文件下载接口。
