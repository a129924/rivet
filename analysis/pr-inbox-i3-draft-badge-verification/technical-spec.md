# I3 · Inbox Draft 徽章驗證技術規格

沿用 `PRInboxFacade(selfReviewSource:)` 與 `GitHubSelfReviewSource`。完整候選成功後，E027 以公開 `GitHubRestClient` 逐筆發出 `GET /repos/{owner}/{repo}/pulls/{pull_number}` 給受控 REST。空清單與候選查詢失敗無詳情請求。 [PR Inbox 契約](../../docs/architecture/bounded-contexts/pr-inbox.md) · [GitHub 詳情規格](../../docs/github-api/rest-pr-reader.md#pull-request-detail)

| 詳情結果 | 實驗狀態 | 原生列 |
| --- | --- | --- |
| HTTP 200，`number` 相同、`base.repo.full_name` 不分大小寫相符，JSON `draft: true` | Draft | 顯示並讀出 `Draft` |
| 同一歸屬且 JSON `draft: false` | 非 Draft | 省略徽章 |
| 缺值、null、錯型、解碼失敗、HTTP 或傳輸失敗、歸屬不符 | 未知 | 省略徽章並保留列 |

以完整 `owner/repo#number` 作列識別。正例使用既有選用列顯示欄位承載徽章文案，實驗保留三態。Session 一次發布本輪列及有效選取。候選查詢失敗沿用既有不可用或保留舊資料狀態。取消的載入不發布新列。

共用實驗宿主提供局部清單入口給 E027，沿用 Variant B、刷新、狀態、Session 選取與焦點。原入口供 E026。E027 以原生 SwiftUI List 組合標題、PR 識別和可選徽章。940／420 pt 均保留文字徽章及 PR 識別。 [原生互動契約](../../docs/presentation/native-interaction-contract.md)
