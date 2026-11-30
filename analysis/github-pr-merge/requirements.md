# 直接合併單一 PR｜需求

Topic `github-pr-merge`。Human 已確認對話版計畫，授權先建立 `feat/github-pr-merge` 的獨立工作樹，再完成受限實作。若實作與驗收沒有重大問題，授權單一 topic commit、push 並開以 `dev` 為目標的 Draft PR，交回 Human Review。

## 使用者意圖

合併使用者以明確方法確認過的單一 PR 版本。呼叫端須同時提供該 PR 的 GraphQL node ID、已審閱的完整 head OID 及所選方法。head 在確認後變更時，GitHub 必須依原始 OID 拒絕合併。結果待核對時，先讀回同一 PR，避免重送。

## 範圍與驗收

在既有寫入 target 提供套件內入口，查核身分、狀態、head 和 repository 所選方法，再提交 GitHub GraphQL mutation。呼叫端須能區分已確認合併、原已合併、未送出、明確拒絕、待核對和有證據的版本變更。以受控回應驗收。

產品 UI、正式呼叫端接線、REST 或協定 fallback、Merge Queue、Auto-merge、stacked PR、管理員繞過、自訂 commit 訊息、刪除分支及真實遠端合併驗收在範圍外。GitHub 持有 PR 狀態，無本機資料遷移。 [GitHub mutation](https://docs.github.com/en/graphql/reference/pulls#mergepullrequest)

正式呼叫端以 `owner/repository#number` 定位，在同一筆可信讀取取得 `PullRequest.id` 與 `headRefOid`，核對 repository 歸屬、PR 編號與使用者所見版本，將兩值和所選方法固定成合併意圖。Reader 現有 review merge state 結果可供應 OID。新 head 必須呈現並重新確認。 [Reader 契約](../../docs/architecture/bounded-contexts/pr-reader.md#github-graphql-審閱與合併狀態讀取)
