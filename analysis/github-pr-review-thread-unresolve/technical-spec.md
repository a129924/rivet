# 重新開啟單一 PR 審閱對話｜技術規格

## 套件入口

在 `RivetPRWriteGitHub` 的 `PRReviewThreadResolver` 新增 `package func unresolve(_ request: Request) async -> UnresolveOutcome`。重用既有的 `init(client:)`、`Request`、`NotSubmitted` 與 `Rejection`。新增 `package` 可見、`Sendable`、`Equatable` 的 `UnresolveOutcome`。Apollo 型別留在寫入 target 內。保留 Resolve 既有結果型別及呼叫方式。

| 結果 | 證據或原因 |
| --- | --- |
| `.confirmed(pullRequestID:threadID:)` | 可採信的 GitHub 收據確認同一 PR 與 thread 的 `isResolved == false`。回傳收據 ID。 |
| `.alreadyUnresolved(pullRequestID:threadID:)` | 提交前證據已確認同一 PR 與 thread 為未解決。回傳查核 ID。 |
| `.notSubmitted(NotSubmitted)` | `invalidInput`、`cancelledBeforeSubmission`、`targetMismatch`、`permissionDenied`、`preflightUnavailable`。 |
| `.rejected(Rejection)` | `authenticationRequired`、`forbidden`、`notFound`。 |
| `.needsVerification` | 已進入 `perform`，結果缺少充分證據。呼叫端先重讀該 thread。 |

## 查核與提交

1. 驗證已核對的 PR node ID 及 GraphQL thread ID。拒絕空值與含 Unicode 空白、換行或控制字元的值，保留原始 UTF-8 並按位元組比對。驗證後及查詢前檢查取消。
2. 同一個已就緒的 `GitHubGraphQLServing` 以 `PullRequestReviewThreadUnresolvePreflight($threadId: ID!)` 對 `node(id: $threadId)` 執行一次 `fetch`，由 `PullRequestReviewThread` inline fragment 選取 `id`、`pullRequest.id`、`isResolved` 和 `viewerCanUnresolve`。查詢返回或拋錯後觀察取消，查核期間的 `CancellationError` 或 `URLError.cancelled` 回未送出取消。
3. 查核採用 `.server` 來源及未受影響的 `node.__typename`、身分與狀態證據。可信型別或任一 ID 不符回 `.targetMismatch`。空 node、非伺服器來源、查詢失敗或必要證據不足回 `.preflightUnavailable`。同一 thread 的 `isResolved == false` 回 `.alreadyUnresolved`，該判定只採身分與狀態。已解決時，權限欄位不可採信回 `.preflightUnavailable`，可信的 `false` 回 `.permissionDenied`，可信的 `true` 才進入提交。
4. 在進入 `perform` 前再次觀察取消。用同一 client 呼叫一次 `UnresolvePullRequestReviewThread($threadId: ID!)`，mutation 欄位為 `unresolveReviewThread(input: {threadId: $threadId})`。使用原始 thread ID，並取 `thread.id`、`thread.pullRequest.id`、`thread.isResolved`。共用 client 透過既有 Bearer 與 `POST https://api.github.com/graphql` 處理，明確 HTTP `401` 後最多一次認證復原及重送。此處 `fetch`、`perform` 次數以 Adapter 邊界計，待核對交由呼叫端先重讀。 [GitHub thread 欄位](https://docs.github.com/en/graphql/reference/pulls#pullrequestreviewthread) · [GitHub mutation](https://docs.github.com/en/graphql/reference/pulls#unresolvereviewthread)

## 回應證據與分類

共用 Resolve 的 ID 檢核、GraphQL error path 驗證與拒絕判讀，後者接收對應的 mutation 根欄位。缺失、無效的 error path，或路徑與判定所需欄位相同、為其祖先或後代，使該判定的證據不可採信。合法且無關的 partial errors 可接受。

採信 `.server` 的 mutation 收據。兩個 ID 與請求的原始 UTF-8 一致、`isResolved == false`，且 `unresolveReviewThread.thread` 下的三個必要欄位證據可採信，回 `.confirmed`。共用 client 的終止認證錯誤 `authenticationRequired`、`invalidAuthorizationToken`、`httpStatus(401)` 回 `.rejected(.authenticationRequired)`。伺服器缺 payload 且至少有一項 GraphQL error 時，若全部 errors 的 path 恰為 `["unresolveReviewThread"]` 且結構化類型一致為 `UNAUTHORIZED`、`FORBIDDEN` 或 `NOT_FOUND`，依序回 `.authenticationRequired`、`.forbidden`、`.notFound` 拒絕。同一 error 的 `type` 與 `extensions.type` 若都出現，須一致。

其餘提交後結果回 `.needsVerification`。涵蓋 payload／thread 缺失、非伺服器來源、身分不符、仍已解決、證據受錯誤影響、混合類型或不可信的 errors、裸 HTTP `403`／`404`、逾時或斷線。提交後只取得取消亦待核對，已取得可信收據時依收據判定。 [#115 技術規格](../github-pr-review-thread-resolve/technical-spec.md)

## 固定產碼

新增 `PullRequestReviewThreadUnresolve.graphql` 及設定中的 operation 路徑。沿用 Apollo iOS 2.1.2、`PRWriteGitHubGraphQL` namespace、既有 Swift 檔頭與固定 Reader schema SHA-256 `a70103efc655a6b81afa69cdbce8b27d90d8202270b19ea54130e95c650047b7`。暫存區校準結果為 353→356 檔，新增 query、mutation、payload 三檔，修改 `SchemaMetadata`，零刪除。正式產碼從受限輸入離線再生成。 [再生成流程](../../docs/architecture/github-pr-graphql-writes.md#離線再生成) · [執行計畫](../../plan/github-pr-review-thread-unresolve/github-pr-review-thread-unresolve.plan.md)
