# I3 · Inbox Draft 徽章執行計畫

Topic `pr-inbox-i3-draft-badge-verification`。整合基線 `dev` `7d8b26c`。分支 `chore/pr-inbox-i3-draft-badge-verification`。實作與驗證均由指定獨立 feature worktree 執行。 [需求](../../analysis/pr-inbox-i3-draft-badge-verification/requirements.md) · [技術規格](../../analysis/pr-inbox-i3-draft-badge-verification/technical-spec.md) · [帳本](pr-inbox-i3-draft-badge-verification.step.md)

## swift-implementation

| 欄位 | 契約 |
| --- | --- |
| Goal | 在 Variant B 原生 Inbox 驗證已確認的 `Draft` 徽章與 VoiceOver 歸屬。 |
| Non-Goal | 正式 App 採用及正式讀取策略另立 topic。 |
| In-Scope | E027 的受控詳情、三態、原生列、刷新、選取與焦點、DB-01～05 及本機審閱工具。 |
| Out-Of-Scope | Draft 篩選、排序及寫入、真人 GitHub／OAuth、正式 App 接線、正式 API 與資料契約變更。 |
| ReadOnly | `Sources/`、`Tests/`、根 `Package.swift`／`Package.resolved`、`packages/RivetHTTPClient/`、`experiments/E026/`、共用宿主 `InboxExperimentSession.swift` 與 `Package.swift`、BC／API 契約及實驗交付索引。 |
| Written | 本 topic 四份規劃檔及下列 E027 檔案。 |
| Deleted | 無。 |
| Modify | `experiments/support/InboxExperimentSupport/Sources/InboxExperimentSupport/InboxExperimentWorkspace.swift`。Human 接受有限結果後，於 `docs/presentation/pr-inbox-visual-adoption.md` 增列證據。 |
| TestCase | DB-01～05。 |

E027 預計檔案如下。

- `experiments/E027/{Package.swift,Package.resolved,README.md}`
- `experiments/E027/Sources/InboxDraftBadgeVerification/` 下的 `InboxDraftBadgeVerificationApp.swift`、`InboxDraftBadgeQuery.swift`、`InboxDraftDetailREST.swift`、`InboxDraftBadgeFixtureREST.swift`、`InboxDraftBadgeList.swift`
- `experiments/E027/Tests/InboxDraftBadgeVerificationTests/InboxDraftBadgeVerificationTests.swift`
- `experiments/E027/scripts/verify.sh`、`experiments/E027/evidence/draft-badge.md`

## TestCase

| ID | 可觀察結果 |
| --- | --- |
| DB-01 | 匹配詳情且 `draft: true` 時，940／420 pt 原生列顯示 `Draft`。VoiceOver 實聽辨識徽章與同列 PR。 |
| DB-02 | `false`、缺值、null、錯型、無法解析、詳情失敗與身分不符皆省略徽章及朗讀。列可閱讀與選取。逐筆紀錄區分非 Draft 與未知。 |
| DB-03 | 同號跨 repo 且 Draft 狀態相反，請求、詳情及畫面列按完整 ID 對應。 |
| DB-04 | 選非首列 Draft，刷新重排後分別驗證 `true → false` 與 `true → 未知`。徽章消失，原 PR 保持選取，來源順序正確。 |
| DB-05 | 候選查詢失敗沿用宿主狀態規則。E026 預設入口及 Inbox／Presentation 回歸通過。 |

## 執行與證據

1. Plan-Creator 建立四份文件，獨立 Plan-Reviewer 檢查。使用者於 2026-11-30 接受計畫並授權隔離實作及有條件交付。
2. Graphify 依來源版本做有界導覽並回讀原碼。圖不可用時以定向原碼查證。Implementer 完成 E027 及共用宿主擴充。
3. Tester 執行 `test`、`regression`、`build`、E026 相容性及原生驗收，保存受測來源、逐筆對照、寬窄截圖、AX 及 VoiceOver 實聽。未取得的證據記為待驗，由 Reviewer 評估影響。
4. Archify 以繁中 sequence 描述接線並做 showcase、deliver 及桌面目視。show-me 彙整受測畫面。Floorplan 在隔離副本核對受測版依賴。PR Lens 以實際差異及直接相鄰元件製作本機變更圖。輔助產物存於本機隔離目錄。
5. Reviewer 獨立核對差異與證據。沒有重大問題時，依 Human 授權檢查 staged diff、記錄單一 topic commit message、提交、推送並開以 `dev` 為目標的 Draft PR。讀回 PR 後交 Human Review。
