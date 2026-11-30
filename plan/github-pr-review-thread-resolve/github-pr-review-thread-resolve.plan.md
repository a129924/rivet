# 單一 PR 審閱對話 Resolve 執行計畫

Topic `github-pr-review-thread-resolve`。獨立工作樹分支為 `feat/github-pr-review-thread-resolve`，起始基線為本機及遠端 `dev` 的 `8b391ecb1e158f3aa437d96cafa78e4db652c3dd`，已包含 #112。 [需求](../../analysis/github-pr-review-thread-resolve/requirements.md) · [技術規格](../../analysis/github-pr-review-thread-resolve/technical-spec.md) · [步驟帳本](github-pr-review-thread-resolve.step.md)

## swift-implementation

檔案均相對於 repository 根目錄。`Written`、`Deleted`、`Modify` 定義允許的 tracked 差異。產碼清單已在暫存區離線校準。

| 欄位 | 契約 |
| --- | --- |
| In-Scope | 套件內單一 thread 的身分、歸屬、狀態與權限查核，`resolveReviewThread`、結果映射、離線產碼、受控測試、長期契約回寫及本機審閱輔助。 |
| Out-Of-Scope | 重新開啟、批次 Resolve、留言寫入、合併、產品 UI、Reader／本機狀態同步、資料遷移及真人遠端寫入驗收。 |
| ReadOnly | 其餘 tracked 路徑。包括 `Package.swift`、`Package.resolved`、`Sources/RivetPRWriteGitHub/PRFileViewedWriter.swift`、`Tests/RivetPRWriteGitHubTests/PRFileViewedWriterTests.swift`、`Sources/BoundedContexts/PRReader/Infra/GitHub/GraphQL/ReviewThreads.graphql`、`Sources/BoundedContexts/PRReader/Infra/GitHub/GraphQL/Schema.graphqls`、`Sources/BoundedContexts/GitHubIntegration/GraphQL/GitHubGraphQLServing.swift`、`Sources/BoundedContexts/GitHubIntegration/GraphQL/GitHubGraphQLClient.swift`、`Sources/BoundedContexts/GitHubIntegration/GraphQL/ApolloGraphQLClient.swift`。 |
| Written | `analysis/github-pr-review-thread-resolve/requirements.md`、`analysis/github-pr-review-thread-resolve/technical-spec.md`、`plan/github-pr-review-thread-resolve/github-pr-review-thread-resolve.plan.md`、`plan/github-pr-review-thread-resolve/github-pr-review-thread-resolve.step.md`、`Sources/RivetPRWriteGitHub/PRReviewThreadResolver.swift`、`Sources/RivetPRWriteGitHub/GraphQL/Codegen/PullRequestReviewThreadResolve.graphql`、`Tests/RivetPRWriteGitHubTests/PRReviewThreadResolverTests.swift`、`Sources/RivetPRWriteGitHub/GraphQL/Generated/Operations/Queries/PullRequestReviewThreadResolvePreflightQuery.graphql.swift`、`Sources/RivetPRWriteGitHub/GraphQL/Generated/Operations/Mutations/ResolvePullRequestReviewThreadMutation.graphql.swift`、`Sources/RivetPRWriteGitHub/GraphQL/Generated/Schema/Objects/ResolveReviewThreadPayload.graphql.swift`。 |
| Deleted | 無。 |
| Modify | `Sources/RivetPRWriteGitHub/GraphQL/Codegen/apollo-codegen-config.json`、`Sources/RivetPRWriteGitHub/GraphQL/Generated/Schema/SchemaMetadata.graphql.swift`、`docs/architecture/github-pr-graphql-writes.md`、`docs/github-api/graphql-write-actions.md` 的 Resolve 條目。 |
| Goal | 呼叫端能對指定 PR 的單一 thread 執行 Resolve，區分已確認解決、原已解決、未送出、明確拒絕與待核對。 |
| Non-Goal | 完整審閱工作流與自動回讀或同步。待核對時由呼叫端先重新讀取該 thread。 |
| TestCase | RT01 查核結果及送出次數。RT02 mutation 收據與拒絕證據。RT03 取消及未知結果。RT04 固定產碼、回歸及路徑核對。 |

## 驗收

| 測試 | 通過條件 |
| --- | --- |
| RT01 | 經套件入口注入受控 client。無效輸入與查詢前取消各為零次 `fetch`／`perform`。已解決、目標型別或 ID 不符、權限不足、空節點、不可採信查核或讀取失敗均為一次 `fetch`、零次 `perform`，並回對應結果。已解決可獨立於權限欄位確認。 |
| RT02 | 合格請求一次 `fetch`、一次 `perform`，比對實際 operation 和原始 thread ID。覆蓋一致收據、無關 partial error、必要欄位受影響、空或不符收據、`isResolved == false`、非伺服器來源、三類一致的結構化拒絕、混合或不可信 errors、終止認證拒絕及裸 HTTP `403`／`404`。 |
| RT03 | 覆蓋查詢中或返回後取消、進入 `perform` 後取消及斷線。核對查核後取消為零次 `perform`。進入 `perform` 後依技術規格區分可信收據與待核對。核對無 Adapter 自動重送或讀回，client HTTP `401` 復原由既有回歸覆蓋。 |
| RT04 | 比對固定 schema SHA-256、Apollo iOS 2.1.2 及正規化後的全部離線產碼。執行 `swift test`、`scripts/check-swift-format.sh`、`swiftlint lint --strict` 與 `git diff --check`，覆蓋 #112 Files Viewed、共用 client、Reader 回歸。獨立核對實際 tracked 差異及允許的新檔。 |

產碼若與規劃校準不同，先核對輸入與版本。仍有出入時，交 Plan-Creator 修正正式清單、獨立 Plan-Reviewer 複核；如需改變已鎖定範圍，停在 Human Check。產碼由 Apollo 再生。

## 本機審閱輔助

下列產物置於忽略的本機路徑或暫存區，步驟帳本記錄實際結果。以完成的程式與差異為來源。工具不可用或驗證失敗時，記錄限制並以原始碼、測試和實際差異核對相同重點。交付依 RT01–RT04 與獨立審查判定。 [#112 本機審閱先例](../github-pr-file-viewed-write/github-pr-file-viewed-write.plan.md#本機審閱輔助)

| 工具 | 產物及核對 |
| --- | --- |
| `archify` | 產生繁中 sequence、英文 viewer。執行 showcase `validate`／`deliver`，核對 9 項檢查、0 composition errors、0 warnings。以 `visual-check` 核對 1440×900、1600×1000、1920×1080、2048×1320，目視最小及最大尺寸的亮暗截圖。產物置於 ignored 路徑或暫存區。 |
| `pr-lens` | 固定 CLI 0.11.0。檢查可追溯的實際 base／head 或受限差異及允許的未追蹤新檔，保留相關未變更鄰居。重查工作樹是否有既有 overlay，有則沿用。於工作樹外暫存區執行 `validate`、light render 及 manifest 核對。本機審閱限本機操作。 |
| `graphify` | 固定 0.9.73，每次呼叫設 `GRAPHIFY_NO_AUTO_REFRESH=1`。僅用可追溯至受查版本的既有圖，執行限定 `query`／`path`／`explain`。目前未找到可用 Graphify 圖。仍無時，以 `rg`、Swift 及固定 schema 核對。 |
| `show-me` | 依實際入口、查核、一次 `perform` 及 RT01–RT03 證據更新步驟帳本的呼叫樹。 |
| `floorplan` | 現有 ignored 地圖落後基線，且未指派 `RivetPRWriteGitHub`。只在 feature worktree 的複本補既有寫入區的必要分組及 Resolve flow，保留其他手寫描述、自訂 flows 與歷史。Recent work 只標本題。核對連結、health、掃描限制及敏感資料排除。具本機預覽權限時檢視，分別記錄靜態核對及目視結果。 |

## 交接與交付條件

獨立 Plan-Reviewer 審查實際四檔、九欄及範圍。明示 `approved` 後交 Implementer 實作。獨立 Tester 執行 RT01–RT04，獨立 Reviewer 依實際差異與證據審查。仍成立的契約由實作回寫長期文件。

Human 已授權在上述獨立工作樹實作。驗收及獨立成果審查無重大問題，且 staged diff 符合九欄與單一 topic 時，依 `git-commit-convention` 核對並記錄建議訊息，按本次明示授權直接執行單一 topic commit、push 分支並建立以 `dev` 為目標的 Draft PR。建立及讀回後停在 Human Review。若驗收未達標、審查未批准、差異越界或已鎖定範圍需改變，停於提交前。 [步驟帳本](github-pr-review-thread-resolve.step.md)
