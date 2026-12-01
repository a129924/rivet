# I3 · Inbox Needs Review 執行計畫

Topic `pr-inbox-i3-needs-review-verification`。基線 `dev` `e1a9fe7`，隔離分支 `codex/pr-inbox-i3-needs-review-verification`。各階段修改及驗證使用指定 feature worktree。 [需求](../../analysis/pr-inbox-i3-needs-review-verification/requirements.md) · [技術規格](../../analysis/pr-inbox-i3-needs-review-verification/technical-spec.md) · [帳本](pr-inbox-i3-needs-review-verification.step.md)

## swift-implementation

| 欄位 | 契約 |
| --- | --- |
| Goal | 從獨立原生 Inbox 切換至 Needs Review，閱讀當前直接指派給自己的 open PR，並可切回自查。 |
| Non-Goal | 正式 Rivet Inbox、Header 接線、正式跨作者工作流與正式 adapter 採用另立 topic。 |
| In-Scope | E028 唯讀雙檢視、跨作者與跨 repo、完整分頁、手動刷新、撤回指派、選取與焦點、切換競態、受控原生驗收。 |
| Out-Of-Scope | 其他 Bounded Context、正式 Logic／Domain／Integration 變更、Mentioned、All 聚合、團隊審閱列入、通知、寫入、帳號切換、排序及持久化。NR-06 為另行授權的條件式真人補證。 |
| ReadOnly | 依下列精確路徑。正式 Sources、Tests 與根套件配置屬唯讀範圍。 |
| Written | 四份 planning artifacts、E019 實驗工廠與 E028 檔案，依下列精確路徑。 |
| Modify | 依下列精確路徑及寫入時機。 |
| Deleted | None。 |
| TestCase | NR-01～NR-06。 |

### ReadOnly

- `Package.swift`
- `Package.resolved`
- `packages/RivetHTTPClient/Package.swift`
- `Sources/BoundedContexts/PRInbox/PRInboxFacade.swift`
- `Sources/BoundedContexts/PRInbox/RefreshInboxUseCase.swift`
- `Sources/BoundedContexts/PRInbox/ReviewRequestSource.swift`
- `Sources/PRInboxGitHub/GitHubSelfReviewSource.swift`
- `Sources/Presentation/PRInbox/InboxHeader.swift`
- `Sources/Presentation/PRInbox/InboxWorkspace.swift`
- `Sources/Presentation/PRInbox/PullRequestList.swift`
- `Sources/Presentation/PRInbox/PullRequestRow.swift`
- `Sources/Presentation/PRInbox/PullRequestRowPresentation.swift`
- `Sources/Presentation/PRInbox/InboxListStatus.swift`
- `docs/architecture/bounded-contexts/pr-inbox.md`
- `docs/github-api/rest-inbox-discovery.md`
- `docs/presentation/native-interaction-contract.md`
- `analysis/pr-inbox-header/technical-spec.md`
- `experiments/E019/README.md`
- `experiments/E019/Package.resolved`
- `experiments/E019/Sources/InboxSearch/GitHubReviewRequestSource.swift`
- `experiments/E019/Sources/InboxProbe/InboxProbe.swift`
- `experiments/E019/Tests/InboxSearchTests/GitHubReviewRequestSourceTests.swift`
- `experiments/E025/README.md`
- `experiments/E026/README.md`
- `experiments/E026/Package.swift`
- `experiments/E026/scripts/verify.sh`
- `experiments/E027/README.md`
- `experiments/E027/Package.swift`
- `experiments/E027/scripts/verify.sh`
- `experiments/support/InboxExperimentSupport/Package.swift`
- `experiments/support/InboxExperimentSupport/Sources/InboxExperimentSupport/InboxExperimentWorkspace.swift`

### Written

- `analysis/pr-inbox-i3-needs-review-verification/requirements.md`
- `analysis/pr-inbox-i3-needs-review-verification/technical-spec.md`
- `plan/pr-inbox-i3-needs-review-verification/pr-inbox-i3-needs-review-verification.plan.md`
- `plan/pr-inbox-i3-needs-review-verification/pr-inbox-i3-needs-review-verification.step.md`
- `experiments/E019/Sources/InboxSearch/ReviewRequestExperimentSource.swift`
- `experiments/E028/Package.swift`
- `experiments/E028/Package.resolved`
- `experiments/E028/README.md`
- `experiments/E028/Sources/InboxNeedsReviewVerification/InboxNeedsReviewVerificationApp.swift`
- `experiments/E028/Sources/InboxNeedsReviewVerification/InboxNeedsReviewWorkspace.swift`
- `experiments/E028/Sources/InboxNeedsReviewVerification/InboxNeedsReviewQuery.swift`
- `experiments/E028/Sources/InboxNeedsReviewVerification/InboxNeedsReviewFixtureREST.swift`
- `experiments/E028/Tests/InboxNeedsReviewVerificationTests/InboxNeedsReviewVerificationTests.swift`
- `experiments/E028/scripts/verify.sh`
- `experiments/E028/evidence/acceptance.md`

### Modify

- `experiments/E019/Package.swift`，新增實驗專用 library product。
- `experiments/support/InboxExperimentSupport/Sources/InboxExperimentSupport/InboxExperimentSession.swift`，支援淘汰未完成的刷新，保留既有呼叫行為。
- `docs/presentation/pr-inbox-visual-adoption.md`，只在 Human 接受受控成果後補記本輪證據。Draft PR 交付階段此檔保持唯讀。

## TestCase

| ID | 情境與預期 | 驗收證據與依據 |
| --- | --- | --- |
| NR-01 | 選 Needs Review，跨作者、跨 repo 正例按來源順序顯示。逐列核對 owner、repo、編號、標題。僅團隊指派、僅提及、已撤回與 closed 均不入列。 | 合成 REST 的實際請求、符合查詢的回應和原生列對照。E019、Inbox 契約及原生契約 §4。 |
| NR-02 | 選非首列，完整刷新重排後保留選取。下一次完整成功省略撤回指派的原列，回到第一列。同號跨 repo 各自可辨。 | 選取與清單快照及原生操作。原生契約 §7、§11。 |
| NR-03 | 完整零筆清除選取、顯示空清單。首次失敗顯示錯誤，第二頁失敗或 incomplete_results 同屬失敗。有同檢視完整舊列則保留並標示可能非最新，等待第二頁時不發布首批新列。 | 可控分頁及原生狀態對照。Inbox Failure Contract、原生契約 §4。 |
| NR-04 | 切回自查只見自己建立的 open PR，含符合條件的 Draft。舊 Needs Review 請求可晚到，快速切回可開始新請求。舊成功或失敗無法覆蓋目前列、選取、狀態或焦點。 | 確定性延遲、閉環切換與原生選取及焦點核對。原生契約 §4、§7。 |
| NR-05 | 940／420 pt 運作雙選項、清單、刷新和狀態。可透過輔助技術辨識名稱、選取及狀態。E019 CLI／測試、E026／E027 及正式 Inbox／Presentation 回歸通過。 | 受控 App 建置及回歸紀錄。保留 940／420 pt 原生畫面核對版型，並以 VoiceOver 或 AX 樹核對名稱、選取與狀態。明列缺少的證據與未驗項。原生契約 §8、§10。 |
| NR-06 | 有另外授權、既有 OAuth 工作階段及獨立核對的 open／直接指派正例時，原生列四欄與正例一致。 | 當次帳號與樣本的核對結果，私人資料留本機。E019 真人判準。本輪未執行。 |

## 執行與交付

1. 四份規劃文件建立後，獨立 Plan-Reviewer 核對九欄、路徑及驗收條件。Human 於 2026-12-01 接受計畫並授權隔離實作，以及無重大問題時的單一 topic commit、push 和 Draft PR。
2. Graphify 先限域導覽並以原碼核對結果。沒有可用本機圖時，以定向原碼查核完成接線前的導覽。Implementer 在指定 feature worktree 完成受控 App 和測試。
3. Tester 驗證 NR-01～05，保存受測版本、請求、原生呈現和回歸證據。若有證據缺口，記錄它對驗收的影響。Reviewer 依驗收證據與實際差異給獨立 verdict。
4. 無重大問題時，依 commit 慣例檢查 staged diff 的單一 topic 邊界，提交、推送並開啟目標為 `dev` 的 Draft PR。依實際 base／head 製作、驗證並渲染本機 PR Lens，讀回 Draft 狀態後交 Human Review。
