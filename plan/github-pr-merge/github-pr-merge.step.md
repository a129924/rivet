# 直接合併單一 PR｜步驟帳本

最後更新 2026-11-30。分支 `feat/github-pr-merge`，基線 `f0e56a0`。目前 phase 為交付，當前步驟 `MG-D01`，狀態 `pending`。 [執行計畫](github-pr-merge.plan.md)

| ID | 狀態 | Owner role | 完成條件 | 驗證證據 |
| --- | --- | --- | --- | --- |
| MG-H01 | completed | Human | 確認計畫及工作樹實作授權。 | Human 已確認。功能工作樹的 Git HEAD 為 `f0e56a0`。 |
| MG-P01 | completed | Plan-Creator | 落地同 slug 四檔及產碼路徑。 | Apollo 2.1.2 離線校準 356→363，新增 7、修改 metadata 1。 |
| MG-P02 | approved | Plan-Reviewer | 獨立審查四檔、九欄與技術契約。 | 獨立 Plan-Reviewer 明示 approved，無必修發現。 |
| MG-I01 | completed | Implementer | 完成 Swift 入口、operations、產碼、測試與文件。 | 既有寫入基線 20 項通過。最小入口的 8 項測試出現預期斷言失敗，接線後 8 項通過。 |
| MG-I02 | completed | Implementer | 準備本機審閱輔助並記錄限制。 | Archify、Show-me、Floorplan 已核對，Graphify 改用原始碼確認。PR Lens 於 MG-D01 依實際 commit 及 PR 讀回產出。 |
| MG-T01 | completed | Tester | 獨立執行 MG01–MG04。 | 最終重建 683 tests／84 suites 通過，SwiftFormat、SwiftLint 990 檔零違規及 Git diff check 通過。Apollo 2.1.2 離線重生 363 份 Swift 位元組一致。新增 14、修改 4、刪除 0。 |
| MG-R01 | approved | Reviewer | 獨立審查實際差異與證據。 | 獨立 Reviewer 明示 approved，無重大或必修發現。 |
| MG-D01 | pending | Implementer | 符合授權條件時 commit、push、Draft PR 並讀回。 | 待交付。 |

## Blockers

初跑 SwiftLint 三項診斷已修正。初跑全量有一個既有 OAuth 登出測試出現兩項斷言失敗，該測試與 OAuth 產品路徑未在本題變更。後續單測、同 binary 全量重跑及最後重建全量皆通過，初跑原因未確定。

## 本機審閱證據

- Archify 繁中 sequence 與英文 Viewer 置於 `.build/topic-evidence/github-pr-merge/archify/sequence.html`。Showcase 9/9、0 errors、0 warnings。四種桌面尺寸包含檢查皆通過，已目視最小及最大尺寸亮暗共四張截圖。HTML SHA-256 `a716b4ac394cb1c82e794595a68e13eb6aead373e3ee124c6e0ea1a8ad925aed`。
- Floorplan 位於功能工作樹 ignored 的 `floorplan/index.html`。以來源 `4955cff` 的地圖刷新，保留原三條流程及原 Recent work，再加合併 flow 與三張卡片。1,393 份程式檔、零未分配、零高嚴重度 Health 項目。既有 Reader 分組警告及未補描述仍保留，掃描器未辨識驗證工具的 server routes，該項登入檢查無資料。已用本機 Chrome 截圖檢視地圖與新卡片。
- Graphify 0.9.73 可執行，兩個相關工作樹均無可對應的 `graphify-out/graph.json`。以 `rg`、Swift、operations 與固定 schema 核對關係。
- PR Lens 於讀回實際 Draft PR 後，以該 head 與基線差異在工作樹外產出及驗證。

~~~text
PRMerger.merge
├─ 無效輸入或送出前取消 → 未送出
└─ fetch：查核原 PR、狀態、head 及方法（MG01）
   ├─ 同一 PR 已合併 → 原已合併
   ├─ 其他未通過查核 → 未送出
   └─ perform 一次：以原始 OID 和所選方法提交（MG02、MG03）
      └─ 回應 → 已確認、明確拒絕或待核對
~~~

## Human Check

Human 已允許在 feature-worktree 實作。若無重大問題，已授權單一 topic commit、push 並開 Draft PR。讀回 Draft PR 後停在 Human Review。
