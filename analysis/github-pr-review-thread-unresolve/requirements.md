# 重新開啟單一 PR 審閱對話｜需求

Topic 為 `github-pr-review-thread-unresolve`。規劃及執行基線為 `dev` 的 `7d8b26c6f809cc71122a2c5f9ad448b2dfb3750c`，已包含 #115 的 Resolve 和 #112 的 Files Viewed。 [基線](https://github.com/a129924/rivet/commit/7d8b26c6f809cc71122a2c5f9ad448b2dfb3750c) · [PR #115](https://github.com/a129924/rivet/pull/115) · [PR #112](https://github.com/a129924/rivet/pull/112)

## 目標與範圍

套件呼叫端提供已核對的 PR node ID 及 `PullRequestReviewThread.id`，以明確的 Unresolve 意圖重新開啟指定 PR 的單一審閱對話。GitHub 擁有遠端 resolved 狀態，`RivetPRWriteGitHub` 負責查核、提交與結果。PR Reader 的責任是供應讀取資料。 [PR Reader](../../docs/architecture/bounded-contexts/pr-reader.md) · [GitHub PR GraphQL 寫入](../../docs/architecture/github-pr-graphql-writes.md)

操作涵蓋 thread 身分、PR 歸屬、現在狀態與必要權限的查核，隨後依證據決定是否送出 `unresolveReviewThread`。批次操作、Resolve 行為變更、留言與 PR 狀態寫入、產品 UI、Reader 或本機同步、資料遷移和真人遠端寫入驗收排除於本題。呼叫端在待核對時先重新讀取 thread。 [GitHub mutation](https://docs.github.com/en/graphql/reference/pulls#unresolvereviewthread)

## 驗收條件

1. 無效 ID、目標不符、查核失敗、權限不足或提交前觀察到取消，均為零次 mutation。
2. 查核可採信且顯示同一 thread 原已未解決，回報既有狀態，零次 mutation。
3. 已確認重新開啟須有可採信的 GitHub 收據，PR ID 與 thread ID 相符，且 `isResolved == false`。
4. 明確拒絕與待核對各有結果。提交後未取得可信收據或明確拒絕時，回報待核對，Adapter 的提交次數依技術規格限制。

Human 已核准對話版計畫、指定獨立工作樹實作，並授權檢查通過且獨立審查無重大問題後，執行單一 topic commit、push 並開啟以 `dev` 為目標的 Draft PR。 [技術規格](technical-spec.md) · [執行計畫](../../plan/github-pr-review-thread-unresolve/github-pr-review-thread-unresolve.plan.md)
