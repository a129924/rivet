# 重新開啟單一 PR 審閱對話｜執行計畫

Topic `github-pr-review-thread-unresolve`，獨立工作樹分支 `feat/github-pr-review-thread-unresolve`，基線 `dev` 的 `7d8b26c6f809cc71122a2c5f9ad448b2dfb3750c`。分支依 repository 的 `git-branch-naming` 採 `<type>/<work-item>`。 [需求](../../analysis/github-pr-review-thread-unresolve/requirements.md) · [技術規格](../../analysis/github-pr-review-thread-unresolve/technical-spec.md) · [步驟帳本](github-pr-review-thread-unresolve.step.md)

## agent-implementation

檔案均相對 repository 根目錄。`G` 代表 `Sources/RivetPRWriteGitHub/GraphQL`。產碼清單已在暫存區離線校準。`Written`、`Deleted`、`Modify` 定義允許的 tracked 差異。

| 欄位 | 契約 |
| --- | --- |
| In-Scope | 套件內單一 thread 的身分、歸屬、狀態及權限查核，Unresolve mutation、結果映射、離線產碼、受控測試與長期文件回寫，及指定的本機審閱輔助。 |
| Out-Of-Scope | 批次操作、Resolve 行為變更、留言或 PR 狀態寫入、產品 UI、Reader 或本機同步、資料遷移及真人遠端寫入驗收。 |
| ReadOnly | 其餘 tracked 路徑。包括 Reader schema、共用 client、Files Viewed、套件 manifest、依賴鎖檔及 repo 工具設定。 |
| Written | `analysis/github-pr-review-thread-unresolve/requirements.md`、`analysis/github-pr-review-thread-unresolve/technical-spec.md`、`plan/github-pr-review-thread-unresolve/github-pr-review-thread-unresolve.plan.md`、`plan/github-pr-review-thread-unresolve/github-pr-review-thread-unresolve.step.md`、`G/Codegen/PullRequestReviewThreadUnresolve.graphql`、`G/Generated/Operations/Queries/PullRequestReviewThreadUnresolvePreflightQuery.graphql.swift`、`G/Generated/Operations/Mutations/UnresolvePullRequestReviewThreadMutation.graphql.swift`、`G/Generated/Schema/Objects/UnresolveReviewThreadPayload.graphql.swift`。 |
| Deleted | 無。 |
| Modify | `Sources/RivetPRWriteGitHub/PRReviewThreadResolver.swift`、`Tests/RivetPRWriteGitHubTests/PRReviewThreadResolverTests.swift`、`G/Codegen/apollo-codegen-config.json`、`G/Generated/Schema/SchemaMetadata.graphql.swift`、`docs/architecture/github-pr-graphql-writes.md`、`docs/github-api/graphql-write-actions.md` 的 Unresolve 條目與套件入口說明。 |
| Goal | 區分指定 PR 的單一 thread 已確認重新開啟、原已未解決、未送出、明確拒絕及待核對。 |
| Non-Goal | 自動回讀、重送、狀態同步及完整 PR 審閱工作流。 |
| TestCase | UR01 查核與呼叫次數。UR02 mutation 收據與拒絕。UR03 取消與未知結果。UR04 離線產碼、回歸與差異核對。 |

## 驗收

在既有 resolver 測試檔新增獨立 Unresolve suite，沿用受控 Apollo client 與請求記錄，明確提供 Unresolve 的 JSON 回應並保留既有 Resolve 斷言。

| 驗收 | 通過條件 |
| --- | --- |
| UR01 | 無效輸入或查詢前取消時 `fetch`、`perform` 各零次。型別或任一 ID 不符、空節點、查核失敗或不可採信、權限不足或原已未解決時，一次 `fetch`、零次 `perform` 並回對應結果。驗證可信的原已未解決可獨立於權限欄位判定。 |
| UR02 | 合格請求各呼叫一次 `fetch` 及 `perform`。核對實際 operation 及 `threadId` 原始 UTF-8，涵蓋一致收據、無關 partial errors、必要欄位受影響、空 payload 或 thread、ID 不符、仍已解決、非伺服器來源、三類明確拒絕、混合或不可信 errors、終止認證拒絕、裸 HTTP `403`／`404`。 |
| UR03 | 查詢中或返回後觀察到取消時，`perform` 為零。進入 `perform` 後，有可信收據則確認，只取得取消、逾時或斷線則待核對。核對 Adapter 呼叫次數及無自動回讀。 |
| UR04 | 用 Apollo iOS 2.1.2 與固定 Reader schema SHA-256 `a70103efc655a6b81afa69cdbce8b27d90d8202270b19ea54130e95c650047b7` 離線再生成，採既有檔頭正規化並逐檔比對全部 356 檔。執行 `swift test`、`scripts/check-swift-format.sh`、`scripts/check-swiftlint.sh`、`git diff --check`，含 Resolve、Files Viewed、Reader 及共用 client HTTP `401` 回歸。核對實際 tracked 差異與九欄清單。 |

若產碼與校準不同，先核對輸入、版本及正規化。仍有差異時交 Plan-Creator 修正清單、由獨立 Plan-Reviewer 複核，超出已鎖定範圍則停在 Human Check。

## 本機審閱輔助

以實際實作、差異與驗證為來源。工具不可用或驗證失敗時，在步驟帳本記錄實況，以原始碼、測試及實際差異核對相同重點。產品驗收依 UR01–UR04 及獨立 Reviewer 判定。產物限本機 ignored 目錄、工作樹外暫存區或既有步驟帳本。

| 工具 | 產物位置與核對 |
| --- | --- |
| `archify` | 輸出繁中 sequence、英文 viewer 至 `.build/topic-evidence/github-pr-review-thread-unresolve/archify/`。執行 showcase `validate`／`deliver`，核對 9 項檢查、0 composition errors、0 warnings。以 `visual-check` 核對 1440×900、1600×1000、1920×1080、2048×1320，目視最小及最大尺寸的亮暗截圖。 |
| `pr-lens` | 固定既有 CLI 0.11.0。以實際基線與受限差異、允許的新檔和相關未變更鄰居產生工作樹外暫存區的 light render 及 manifest。重查工作樹的既有 overlay，有則沿用。執行 `validate` 並核對 manifest，交付前可用實際 base／head 核對。 |
| `graphify` | 固定既有 CLI 0.9.73，每次設 `GRAPHIFY_NO_AUTO_REFRESH=1`。僅用可追溯至受查版本的既有圖執行限定 `query`／`path`／`explain`，將摘要記入帳本。若仍無可用圖，使用 `rg`、Swift 與固定 schema 核對。 |
| `show-me` | 依實際 `unresolve → fetch → perform` 及各提前回傳支線製作小型呼叫樹，記入步驟帳本並連結 UR01–UR03 證據。 |
| `floorplan` | 以基線 `4955cff` 的既有 ignored 地圖為來源，在功能工作樹的 `floorplan/` ignored 副本增量更新。僅補寫入 target 分組、Unresolve flow、本題 Recent work，保留既有手寫描述、其他流程及歷史。核對連結、Health、未分配檔、掃描限制與敏感資料排除，能本機預覽時另記目視結果。 |

## 交接與交付

獨立 Plan-Reviewer 審查實際四檔、九欄及範圍並明示 `approved` 後，交 Implementer 受限實作及回寫長期文件。接續由獨立 Tester 執行 UR01–UR04，再由獨立 Reviewer 依實際差異及證據審查。`needs-rework` 交原產出角色處理，涉及已鎖定範圍、契約或路徑時交 Human Check。

Human 已授權指定工作樹實作。檢查通過、獨立成果審查無重大問題且 staged diff 符合九欄及單一 topic 時，按 `git-commit-convention` 核對並提出訊息，依已確認的條件式授權完成一個 topic commit、push 分支並開啟以 `dev` 為目標的 Draft PR。建立並讀回 Draft PR 後停在 Human Review。授權條件未達時停在提交前。 [步驟帳本](github-pr-review-thread-unresolve.step.md)
