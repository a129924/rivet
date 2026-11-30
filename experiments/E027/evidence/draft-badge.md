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
| DB-01 | 940 × 560 與 420 × 560 pt 原生截圖均可見 `sample/ui #42` 的 `Draft`。Accessibility 於同列讀取「調整原生側欄, sample/ui #42, Draft」。VoiceOver 人工實聽通過，見下節。 |
| DB-02 | 受控三態涵蓋表列 11 筆。兩種寬度的 Accessibility 樹均有 11 列，只有已確認 Draft 列帶徽章語意。非 Draft 與未知列仍可選取。兩種代表列的 VoiceOver 實聽通過，見下節。 |
| DB-03 | 兩筆 `#42` 請求與回應按完整 PR 識別對應，只有 `sample/ui#42` 顯示徽章。 |
| DB-04 | 420 pt 選取第二列 `sample/ui#42`，兩種刷新均重排為 `sample/missing#17`、`sample/core#42`、`sample/ui#42`。第三列 `AXSelected` 為真，且兩種刷新均移除徽章與 Accessibility 語意。 |
| DB-05 | 原生候選失敗顯示舊資料狀態，保留三列及選取。E026 相容測試與建置通過，原生抽查可讀到預設清單及既有 PR 識別。 |

獨立 Tester 確認 E027 四項測試及五個展開案例、E027 App 建置、48 項 Inbox／Presentation 回歸及 13 個 suites、E026 四項測試及 App 建置通過。回歸首次執行遇既有 manifest probe 的巢狀 sandbox 限制，修正執行環境後同一測試通過。最終 Swift format 和 SwiftLint 嚴格檢查均通過，SwiftLint 檢查八份變動範圍內的 Swift 檔，零違規。

最終受測 E027 執行檔 SHA-256 為 `c4be8e6db55c703a954029c9ffff3b08cf2cd20205faabf124d67601de4a4811`。本機隔離驗收目錄保留寬窄及刷新截圖與 Accessibility 快照。

## VoiceOver 人工實聽

2026-11-30，使用者親自實聽來源提交 `0dfed6c` 的 E027 App。已核對受測執行檔與上列 SHA-256 相符。使用者以 Control + Option 加快速兩下 R 朗讀整列。

| 情境 | 人工觀察 |
| --- | --- |
| DB-01 · 420 pt 窄版 | 「混合 Draft 狀態」的同一次整列朗讀聽到完整標題「調整原生側欄」、`sample/ui #42` 和 `Draft`。 |
| DB-01／02 · 寬版 | `sample/ui #42`、`sample/core #42` 與 `sample/missing #17` 均讀出 PR 識別。只有 `sample/ui #42` 讀出 `Draft`。使用者手動調整為寬版，本輪未另量寬度。 |
| DB-04 · 兩種刷新 | 「轉為非 Draft 並重排」及「詳情失敗並重排」各自刷新後，`sample/ui #42` 都位於第三列且保留選取。整列朗讀讀出 PR 識別並省略 `Draft`。使用者用 VoiceOver 確認兩種刷新後該列仍可辨識為已選取。 |

先前使用游標描述指令時，有一次只聽到「第二列」。上述實聽判定以後續的整列朗讀為據。

## 審閱產物與待驗

- Archify sequence 的 showcase 9/9、零錯誤、零警告。1440×900、1600×1000、1920×1080、2048×1320 containment 通過，並目視檢查最小及最大尺寸的明暗截圖。規格 SHA-256 為 `bd9cd16e41165ac04cd65e920fbd0e693ddc3c65d2efc5eb626d424996ebadf6`，HTML 為 `10603efac64196960484d9deda4cd0a4f8b5c92186b2c7f9adcc5a86dbcc6da1`。
- show-me 彙整受測寬窄及兩種刷新。Floorplan 以隔離副本核對 21/21 份程式檔描述及直接依賴，並以原碼確認注入的受控 REST 呼叫。掃描範圍沒有本機 HTTP server route。
- Graphify CLI 0.9.73 可用。工作樹沒有對應基線的已建 graph，依計畫回讀 Facade、既有自查來源、REST 及實驗宿主原碼。
- 獨立 Reviewer 複審 `approved`，必要修正 0，限此受控 Draft PR。VoiceOver 人工實聽通過。Human 於 2026-11-30 接受 E027 有界成果。 [Draft PR #117](https://github.com/a129924/rivet/pull/117)

## PR #117 Minor 補驗

審查來源為 `0dfed6c74cae51fdcb2ca713e7347547968f2785`。這輪補強限 E027 測試與 test target 依賴。獨立複審 `approved`，必要修正 0。 [Draft PR #117](https://github.com/a129924/rivet/pull/117)

| 直接測試 | 驗證結果 |
| --- | --- |
| 空候選成功 | 從有列且已選取的快照刷新。完整搜尋結果為零筆，請求僅有 `/user`、`/search/issues`，詳情請求為 0。快照為 `.empty`，沒有列或選取。 |
| 詳情載入時取消 | 前兩筆詳情完成後，在最後一筆詳情以可控等待點暫停。等待中保留原列與選取。取消後允許最後一筆正常回傳，驗證未發布新列或 Draft 資料。原列、徽章、選取與狀態均與上份快照相同，覆蓋正常與 stale 前態。 |
| Repository 大小寫 | 候選 `sample/ui#42` 的詳情回傳 `SaMpLe/UI`、同 PR 編號及布林 `true`，徽章出現在原列識別。 |

已向 Human 提供來源 `0dfed6c` 的 940／420 pt 原生截圖。Human 確認 420 pt 實聽完整標題與識別，並確認兩種刷新後的原生選取語意。實聽來源 App 的 SHA-256 見前節。候選的 E027 執行來源及共用宿主與該提交一致。Human 已接受本次補驗及 E027 有界成果。

### 最新 dev 整合

- 測前與測後 GitHub `dev` 皆為 `f0e56a019a0635cf7319f8486678613ece7fb98c`。上游增量為 PR #116 Review Thread Unresolve 與驗收文件，根套件 manifest／pins 與 Inbox／Presentation 直接依賴無差異。 [PR #116](https://github.com/a129924/rivet/pull/116)
- GitHub `refs/pull/117/merge` 為 `39f5f2ed217f55c58257dd140429b1f818c80174`，parents 是舊 `7d8b26c` 與 `0dfed6c`。補驗時 GitHub 顯示 Draft 為 `MERGEABLE`／`CLEAN`，無 checks 列出。該結果適用當時的遠端版本。
- 在隔離 checkout 以最新 `f0e56a0` 整合 `0dfed6c`，產生 tree `73977e5386ccbb1d5ad0b5966999db837177c268`。再套入本機測試與當時的驗收 Markdown，受測候選 tree 為 `df5caf6c440cd3909d55fe1b6801423558da2f5e`。測前後 tree 相符。比對候選與最新 `dev`，正式 Sources／Tests、根套件、WebView 及 E025／E026 一致。
- 同一候選的 E027 `test` 7 項／9 個展開案例、`regression` 48 項／13 個 suites、`build` 均通過。E026 測試 4 項與 App 建置通過。根套件 675 項／83 個 suites 通過，`git diff --check` 與既有六項 pre-commit 檢查均通過。
- 整合候選的 E027 執行檔 SHA-256 為 `4a8d5d25639676d18ac005639391ec2567f6ef870d4d298ff914a45862149268`。本輪測試與證據已完成 DB-H02 Human Review。
