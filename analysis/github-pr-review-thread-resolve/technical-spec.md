# 單一 PR 審閱對話 Resolve 技術規格

## 套件入口

在 `RivetPRWriteGitHub` 新增 `package` 可見、`Sendable` 的 `PRReviewThreadResolver`，以 `init(client: any GitHubGraphQLServing)` 注入已就緒 client。入口為 `resolve(_ request: Request) async -> Outcome`。巢狀 `Request` 與結果型別使用 `package` 可見性及 `Sendable`。輸入為 `Request(pullRequestID: String, threadID: String)`，兩個 ID 都是 opaque GraphQL node ID。拒絕空值與含 Unicode 空白、換行或控制字元的值，保留原始 UTF-8 並以位元組精確比對。呼叫 `resolve` 即表達 Resolve 意圖。Apollo 型別留在 target 內。

| Outcome | 證據或原因 |
| --- | --- |
| `.confirmed(pullRequestID:threadID:)` | 可採信的 mutation 收據確認同一對 PR／thread 已解決。 |
| `.alreadyResolved(pullRequestID:threadID:)` | 可採信的提交前查核確認同一對 PR／thread 原已解決。 |
| `.notSubmitted` | `invalidInput`、`cancelledBeforeSubmission`、`targetMismatch`、`permissionDenied` 或 `preflightUnavailable`。 |
| `.rejected` | `authenticationRequired`、`forbidden` 或 `notFound`。 |
| `.needsVerification` | 已進入 `perform` 且結果仍缺乏足夠證據。 |

## 查核與提交

1. 驗證輸入並檢查取消。以同一 client 一次 `fetch` 執行 `PullRequestReviewThreadResolvePreflight`。用原始 thread ID 作為 `ID!` 變數，查詢 `node(id:)`，以 `PullRequestReviewThread` inline fragment 取 `id`、`pullRequest.id`、`isResolved`、`viewerCanResolve`。只採信 `.server` 回應，並核對型別、兩個 ID 及狀態的證據。查詢返回或拋錯後若觀察到取消，回 `.notSubmitted(.cancelledBeforeSubmission)`。
2. 可信的 node 型別或 ID 不符回 `.notSubmitted(.targetMismatch)`。空 node、查詢失敗、非伺服器回應或必要資料不足回 `.notSubmitted(.preflightUnavailable)`。同一對 PR／thread 的 `isResolved == true` 回 `.alreadyResolved`，此分支不需要權限欄位。尚未解決時，可信的 `viewerCanResolve == false` 回 `.notSubmitted(.permissionDenied)`，可信的 `true` 才進入提交流程。
3. 進入 `perform` 前再次檢查取消。以同一 client 呼叫一次 `ResolvePullRequestReviewThread`，寫法為 `resolveReviewThread(input: { threadId: $threadId })`，`$threadId` 使用 `ID!` 與原始字面。收據取 `thread.id`、`thread.pullRequest.id`、`thread.isResolved`。伺服器收據的兩個 ID 皆相符、狀態為 `true`，且必要欄位可採信才回 `.confirmed`。
4. Adapter 不額外重送或讀回。共用 client 使用既有 Bearer 與 `POST https://api.github.com/graphql`，每次操作僅在明確 HTTP `401` 後可進行最多一次認證復原與重送。步驟中的次數為 Adapter 對 client 的呼叫數。 [GitHub 查核欄位](https://docs.github.com/en/graphql/reference/pulls#pullrequestreviewthread) · [GitHub Resolve mutation](https://docs.github.com/en/graphql/reference/pulls#resolvereviewthread)

## 伺服器證據與結果映射

查核使用 `node.__typename` 辨識型別。核對 PR／thread 身分及狀態時，檢查 `node.id`、`node.pullRequest.id`、`node.isResolved` 的證據。尚未解決才要求 `node.viewerCanResolve` 可採信。收據檢查 `resolveReviewThread.thread.id`、`resolveReviewThread.thread.pullRequest.id`、`resolveReviewThread.thread.isResolved`。缺失或無效的 error path，或 path 與該判定所需欄位相同、為其祖先或後代，使必要證據不可採信。具有合法且無關 path 的 partial errors 可接受。

明確拒絕沿用 #112 的證據界線。伺服器回應缺 mutation payload，且至少一項 GraphQL error，所有 errors 均位於 mutation 根欄位並帶有一致的結構化 `FORBIDDEN`、`UNAUTHORIZED` 或 `NOT_FOUND`，各自對應 `.forbidden`、`.authenticationRequired`、`.notFound`。同一錯誤的 `type` 與 `extensions.type` 若同時出現須一致。Client 的終止認證錯誤 `authenticationRequired`、`invalidAuthorizationToken`、`httpStatus(401)` 也回 `.rejected(.authenticationRequired)`。文字訊息與底層錯誤留在 adapter 內。

空或不符收據、`isResolved == false`、混合或不足以證明結果的 errors、裸 HTTP `403`／`404`、斷線、逾時或進入 `perform` 後只取得取消，均回 `.needsVerification`。Adapter 已取得可信收據時依收據判定。 [#112 寫入結果](../../docs/architecture/github-pr-graphql-writes.md) · [既有 writer](../../Sources/RivetPRWriteGitHub/PRFileViewedWriter.swift)

## 離線產碼

將兩個 operations 放入寫入 target 的 `GraphQL/Codegen/PullRequestReviewThreadResolve.graphql`，由既有 config 明列。沿用 `PRWriteGitHubGraphQL` namespace、Apollo iOS 2.1.2、Reader 固定 schema SHA-256 `a70103efc655a6b81afa69cdbce8b27d90d8202270b19ea54130e95c650047b7` 及既有 Swift 檔頭正規化。規劃階段在暫存區離線校準。350 份基線輸出變為 353 份，新增 query、mutation 及 `ResolveReviewThreadPayload`，修改 `SchemaMetadata`，零刪除。執行階段從正式輸入離線全量重生並逐檔核對。 [再生成流程](../../docs/architecture/github-pr-graphql-writes.md#離線再生成) · [受限檔案清單](../../plan/github-pr-review-thread-resolve/github-pr-review-thread-resolve.plan.md)
