# E028 · Needs Review 驗收

2026-12-01，在以 e1a9fe7 為基線的 feature worktree 驗證。受控 App 的執行檔 SHA-256 為 c6541d957250c0643c788f8b7b1381476059a1e97ee0869b4eb82b0ab1278b67。16 組寬窄截圖與 AX 快照及逐案操作記錄留在本機隔離驗收目錄。

| 案例 | 結果 |
| --- | --- |
| NR-01 · 候選 | 受控 REST 收到直接審閱 qualifier，依合成資料的開啟狀態與指派關係回傳匹配結果。原生列依序為「更新查詢索引」alice/core #42、「調整原生側欄」bob/ui #42、和「補上驗收說明」sample/docs #7。僅團隊指派、僅個人提及、已撤回及 closed 結果均未入列。 |
| NR-02 · 刷新與撤回 | 420 pt 選取 bob/ui #42，等待第二頁時完整舊列及選取仍可讀。完成第二頁後同一 PR 移到第三列且維持選取。撤回後該列離開，選取回到 alice/core #42。 |
| NR-03 · 空／失敗 | 完整零筆清除列，焦點落在「目前沒有直接指派給你的 Pull Request」。無舊資料的失敗同樣沒有列，焦點落在錯誤標題。第二頁失敗及 incomplete_results 保留同檢視完整舊列及 bob/ui #42 的選取，呈現「更新失敗。清單可能不是最新的。」 |
| NR-04 · 雙檢視 | 自查顯示 rivet-viewer/work #8 與合格草稿 sample/self #11。原生等待第二頁時切回自查，畫面及焦點落在自查清單。再次進入 Needs Review 可啟動新刷新。切回自查後仍選中 sample/self #11。確定性測試另讓被淘汰的第二頁成功或失敗於新結果之後完成，兩個 snapshot 的列、選取與狀態均維持當前值。 |
| NR-05 · 原生與回歸 | 940／420 pt 均取得原生畫面並核對版型。AX 顯示 Inbox 檢視、兩個原生 RadioButton、已選檢視、每列名稱、AXSelectedRows 與狀態標題。焦點可在清單或無列狀態標題讀回。 |
| NR-06 · 真人 | 未執行。另行取得授權及可核對樣本後，依真人判準補證。 |

## 受控測試與回歸

- TDD 首次用未實作的刷新淘汰跑出預期失敗。新請求被舊請求的 loading 狀態擋住，舊錯誤覆蓋當前清單。完成實作後同案通過。
- 獨立 Tester 執行 E028 7 項測試／10 個展開案例及 App 建置。E019 12 項測試與 probe CLI 建置，E026 4 項測試及 App 建置，E027 7 項測試及 App 建置，Inbox／Presentation 48 項測試／13 suites 均通過。
- 根套件完整回歸 683 項／84 suites 通過。變更範圍 Swift format strict、SwiftLint strict 零違規。

受控樣本驗證查詢組裝、完整分頁、App 接線與原生可存取語意。GitHub 真人索引及 VoiceOver 人工實聽尚未驗證。 [執行計畫](../../../plan/pr-inbox-i3-needs-review-verification/pr-inbox-i3-needs-review-verification.plan.md)

Graphify 0.9.73 可用。兩個 checkout 均無可用圖索引，已以 Facade、查詢來源及實驗宿主原碼核對接線。獨立成果 Reviewer 明示 approved，必要修正 0。
