# E027 · Inbox Draft 徽章驗收

受控測試先以詳情狀態固定未知執行。實際失敗集中於 `true`／`false` 判定、徽章對應與刷新前置狀態，候選失敗案例通過。

| 初始詳情 | 受控結果 |
| --- | --- |
| `sample/core#42` | 布林 `false`，非 Draft |
| `sample/ui#42` | 布林 `true`，Draft |
| `sample/missing#17`、`sample/null#18`、`sample/wrongType#19`、`sample/malformed#20` | 缺值、null、字串、無效 JSON，各為未知 |
| `sample/unavailable#21`、`sample/transport#22` | HTTP 503、傳輸失敗，各為未知 |
| `sample/wrongRepo#23`、`sample/wrongNumber#24` | 回應 repository、PR 編號不符，各為未知 |
| `sample/wrongField#25` | `draft: true` 搭配錯拼的 `fullName`，判為未知 |

## 受控與原生結果

| 案例 | 結果與可重現證據 |
| --- | --- |
| DB-01 | 940 × 560 與 420 × 560 pt 原生截圖均可見 `sample/ui #42` 的 `Draft`。Accessibility 於同列讀取「調整原生側欄, sample/ui #42, Draft」。實際 VoiceOver 聲音待 Human。 |
| DB-02 | 受控三態涵蓋表列 11 筆。兩種寬度的 Accessibility 樹均有 11 列，只有已確認 Draft 列帶徽章語意。非 Draft 與未知列仍可選取，聲音待 Human。 |
| DB-03 | 兩筆 `#42` 請求與回應按完整 PR 識別對應，只有 `sample/ui#42` 顯示徽章。 |
| DB-04 | 420 pt 選取第二列 `sample/ui#42`，兩種刷新均重排為 `sample/missing#17`、`sample/core#42`、`sample/ui#42`。第三列 `AXSelected` 為真，且兩種刷新均移除徽章與 Accessibility 語意。 |
| DB-05 | 原生候選失敗顯示舊資料狀態，保留三列及選取。E026 相容測試與建置通過，原生抽查可讀到預設清單及既有 PR 識別。 |

獨立 Tester 確認 E027 四項測試及五個展開案例、E027 App 建置、48 項 Inbox／Presentation 回歸及 13 個 suites、E026 四項測試及 App 建置通過。回歸首次執行遇既有 manifest probe 的巢狀 sandbox 限制，修正執行環境後同一測試通過。最終 Swift format 和 SwiftLint 嚴格檢查均通過，SwiftLint 檢查八份變動範圍內的 Swift 檔，零違規。

最終受測 E027 執行檔 SHA-256 為 `c4be8e6db55c703a954029c9ffff3b08cf2cd20205faabf124d67601de4a4811`。本機隔離驗收目錄保留寬窄及刷新截圖與 Accessibility 快照。

## 審閱產物與待驗

- Archify sequence 的 showcase 9/9、零錯誤、零警告。1440×900、1600×1000、1920×1080、2048×1320 containment 通過，並目視檢查最小及最大尺寸的明暗截圖。規格 SHA-256 為 `bd9cd16e41165ac04cd65e920fbd0e693ddc3c65d2efc5eb626d424996ebadf6`，HTML 為 `10603efac64196960484d9deda4cd0a4f8b5c92186b2c7f9adcc5a86dbcc6da1`。
- show-me 彙整受測寬窄及兩種刷新。Floorplan 以隔離副本核對 21/21 份程式檔描述及直接依賴，並以原碼確認注入的受控 REST 呼叫。掃描範圍沒有本機 HTTP server route。
- Graphify CLI 0.9.73 可用。工作樹沒有對應基線的已建 graph，依計畫回讀 Facade、既有自查來源、REST 及實驗宿主原碼。
- 獨立 Reviewer 複審 `approved`，必要修正 0，限此受控 Draft PR。Human Review 待核對 VoiceOver 實際聲音及接受有限結果。
