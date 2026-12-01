# I3 · Inbox Needs Review 步驟帳本

目前 phase 為 Draft PR 交付。 [執行計畫](pr-inbox-i3-needs-review-verification.plan.md)

| ID | 狀態 | Owner role | 完成條件 | 驗證證據或判定 |
| --- | --- | --- | --- | --- |
| NR-H01 | completed | Human | 接受計畫並授權建立 feature worktree、實作及有條件交付 | 2026-12-01 使用者明示接受計畫，要求在獨立 feature worktree 實作，無重大問題時直接 topic commit、push、開 Draft PR。 |
| NR-P01 | completed | Plan-Creator | 建立並讀回四份同 slug 文件 | 四份文件位於 `codex/pr-inbox-i3-needs-review-verification` 的指定 feature worktree。 |
| NR-P02 | completed | Plan-Reviewer | 獨立核對九欄、精確路徑、同 slug 文件和 NR-01～06 | 初審指出 NR-05 需同時保存原生畫面與無障礙證據。Plan-Creator 修正後，獨立複審明示 approved，必要修正 0。 |
| NR-I01 | completed | Implementer | 落實 E028 受控 App、查詢共用與刷新淘汰邏輯 | 復用 E019 搜尋與正式自查；實驗 session 以刷新身分阻止晚到回應。Red 1 項預期失敗、Green 7 項通過。 |
| NR-V01 | completed | Tester | 驗證 NR-01～05、原生建置與回歸 | E028 7 項／10 案，E019 12 項、E026 4 項、E027 7 項、Inbox／Presentation 48 項均通過。940／420 pt 原生與 AX 已核對。見 [驗收紀錄](../../experiments/E028/evidence/acceptance.md)。 |
| NR-R01 | completed | Reviewer | 獨立核對程式差異、驗收證據及寫入範圍 | 獨立 Reviewer 明示 approved，必要修正 0。核對實際路徑、受控證據、共用 session 刷新與既有來源。 |
| NR-D01 | pending | Implementer | 核對 staged diff、單一 topic commit、push、Draft PR 與本機 PR Lens | 受控成果與獨立複審已完成。提交後以實際 Draft PR 及本機 PR Lens 讀回交付狀態。 |
| NR-H02 | pending | Human | 審閱 Draft PR 與受控成果，決定是否採用或調整 | 待 Human Review。 |
| NR-L01 | pending | Human | 提供另外授權和 NR-06 所需前置 | 本輪未授權真人查詢，記為未執行。 |

## Blockers

受控交付無已知重大 blocker。NR-06 的真人授權與前置與本輪受控交付分開。

## Human Check

Draft PR 開啟並讀回後進入 Human Review。由 Human 決定是否接受有限成果。通過 NR-01～05 可評估受控成果的採用。NR-06 依其獨立前置與授權另行判定。

最後更新 2026-12-01（Asia/Taipei）。
