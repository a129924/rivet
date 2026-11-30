# 直接合併單一 PR｜執行計畫

Topic `github-pr-merge`，獨立工作樹分支 `feat/github-pr-merge`，基線 `dev` 的 `f0e56a019a0635cf7319f8486678613ece7fb98c`。 [需求](../../analysis/github-pr-merge/requirements.md) · [技術規格](../../analysis/github-pr-merge/technical-spec.md) · [帳本](github-pr-merge.step.md)

## agent-implementation

`G` 代表 `Sources/RivetPRWriteGitHub/GraphQL`，路徑均相對於 repository 根目錄。

| 欄位 | 契約 |
| --- | --- |
| In-Scope | 套件內資格查核、直接合併、結果映射、Apollo 產碼、受控驗收、文件回寫與本機審閱輔助。 |
| Out-Of-Scope | UI、正式呼叫端、REST fallback、Merge Queue、Auto-merge、stacked PR、管理員繞過、自訂 commit 訊息、刪除分支及真人遠端合併。 |
| ReadOnly | 其餘 tracked 路徑，含 Reader、共用 client、既有 Viewed／Resolve／Unresolve、套件與工具設定。 |
| Written | 四份本 topic planning artifacts。另新增 `Sources/RivetPRWriteGitHub/PRMerger.swift`、`Tests/RivetPRWriteGitHubTests/PRMergerTests.swift`、`G/Codegen/PullRequestMerge.graphql` 與下列七份產碼。 |
| Deleted | 無。 |
| Modify | `G/Codegen/apollo-codegen-config.json`、`G/Generated/Schema/SchemaMetadata.graphql.swift`、`docs/architecture/github-pr-graphql-writes.md`、`docs/github-api/graphql-write-actions.md` 的 Merge 條目。 |
| Goal | 合併指定 PR 的已確認版本，區分五種結果與有明確證據的版本變更。 |
| Non-Goal | 工作流編排、自動讀回或重送、重建分支規則、還原已完成合併。 |
| TestCase | MG01 查核與零寫入、MG02 方法與收據、MG03 競態與未知結果、MG04 產碼與回歸。 |

新增產碼在 `G/Generated/` 下。

- `Operations/Queries/PullRequestMergePreflightQuery.graphql.swift`
- `Operations/Mutations/MergePullRequestMutation.graphql.swift`
- `Schema/CustomScalars/GitObjectID.swift`
- `Schema/Enums/MergeStateStatus.graphql.swift`
- `Schema/Enums/PullRequestMergeMethod.graphql.swift`
- `Schema/Enums/PullRequestState.graphql.swift`
- `Schema/Objects/MergePullRequestPayload.graphql.swift`

## 驗收

| ID | 通過條件 |
| --- | --- |
| MG01 | 無效輸入、取消、空節點、型別或 ID 不符、原已合併、Closed、Draft、head 不符、queue／stack、阻擋或未知狀態、方法未啟用、必要證據不足。核對結果與零次 `perform`。 |
| MG02 | 三種方法和各自旗標、序列化變數、合格請求各一次 `fetch` 和 `perform`。覆蓋可信收據、無關 partial error、必要路徑錯誤、空 payload、ID 不符、未合併、非伺服器來源及明確拒絕。 |
| MG03 | 查核後 head 改變仍提交原始 OID。覆蓋可信 head 衝突、base 變更、泛用或矛盾錯誤、終止認證拒絕、逾時、斷線及取消。待核對後零次後續請求。 |
| MG04 | Apollo iOS 2.1.2、固定 schema SHA-256 `a70103efc655a6b81afa69cdbce8b27d90d8202270b19ea54130e95c650047b7`，依既有檔頭規則正規化並逐檔核對 363 份 Swift。執行 `swift test`、`scripts/check-swift-format.sh`、`scripts/check-swiftlint.sh`、`git diff --check`，包括 Viewed、Resolve／Unresolve 和共用 HTTP 401 回歸。差異須符合九欄。 |

## 本機審閱輔助

- `archify` 以實作產出繁中 sequence、英文 Viewer，置於 ignored `.build/topic-evidence/github-pr-merge/archify/`。showcase validate／deliver 需 9/9、零錯誤、零警告。用 visual-check 驗四種桌面尺寸並目視最小和最大亮暗截圖。
- `pr-lens` 本機 CLI 0.11.0，以實際受限差異、允許的新檔與既有鄰居產出工作樹外的 light render，驗證參照及 manifest。現場重查唯讀 overlay，取得實際 base／head 後複核。
- `graphify` CLI 0.9.73 每次設 `GRAPHIFY_NO_AUTO_REFRESH=1`，只查符合來源版本的既有圖。沒有可用圖時以原始碼、GraphQL operations 和固定 schema 核對。
- `show-me` 以實際實作與 MG01–MG03 寫入帳本的小型呼叫樹。
- `floorplan` 在功能工作樹的 ignored 副本刷新現有地圖，補寫入分組的新檔、合併 flow 與 Recent work。核對連結、未分配檔、Health 與掃描限制並本機預覽。

如個別工具無法執行，記錄具體限制與原始碼、差異或測試替代證據。工具產物留在本機，產品驗收依 MG01–MG04 與獨立 Reviewer 判定。

## 交接

獨立 Plan-Reviewer 審查四檔後，依核准契約實作，交獨立 Tester，並由獨立 Reviewer 審查。若無重大問題且 staged diff 語意單一，依 `git-commit-convention` 核對後，按 Human 已授權的條件完成單一 topic commit、push 與以 `dev` 為目標的 Draft PR。讀回後停在 Human Review。
