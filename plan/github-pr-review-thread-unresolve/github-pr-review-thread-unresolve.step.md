# 重新開啟單一 PR 審閱對話｜步驟帳本

最後更新 2026-11-30。分支 `feat/github-pr-review-thread-unresolve`，基線 `7d8b26c6f809cc71122a2c5f9ad448b2dfb3750c`。目前 phase 為交付，當前步驟 `UR-D01`，狀態 `pending`。 [執行計畫](github-pr-review-thread-unresolve.plan.md)

| ID | 狀態 | Owner role | 完成條件 | 驗證證據 |
| --- | --- | --- | --- | --- |
| UR-P01 | completed | Plan-Creator | 在功能工作樹落地四份同 slug 檔案並讀回，離線校準產碼路徑。 | 同 slug 四檔。Apollo CLI 2.1.2 與固定 schema SHA-256 相符，353→356，新增 query、mutation、payload，修改 `SchemaMetadata`，零刪除。 |
| UR-P02 | approved | Plan-Reviewer | 獨立審查實際四檔、九欄、技術契約、UR01–UR04、授權與停點並明示 verdict。 | 獨立 Plan-Reviewer 明示 `approved`，核對四檔、九欄、驗收及授權，無必須修正事項。 |
| UR-I01 | completed | Implementer | 依核准契約完成套件入口、查核、mutation、產碼、受控測試與長期文件回寫。 | 既有 Resolve 7 項先通過。代表性新測試在接線前出現 3 項預期斷言失敗，實作後 Resolve 與 Unresolve 合計 14 項全通。 |
| UR-T01 | completed | Tester | 獨立執行 UR01–UR04，核對產碼、回歸及實際差異。 | 獨立 Tester 驗收 UR01–UR04 通過。SwiftPM 675 項／83 suites、SwiftFormat、SwiftLint 981 檔零違規及 Git 差異檢查均通過。Apollo 離線比對 356 份 Swift 一致。新增 8 檔、修改 6 檔、零刪除。 |
| UR-R01 | approved | Reviewer | 獨立審查實際差異、Tester 證據與本機審閱輔助的實際結果並明示 verdict。 | 獨立 Reviewer 核對實際程式、差異、驗收及本機審閱證據，明示 `approved`，無必須修正事項。 |
| UR-D01 | pending | Implementer | 交付條件成立時核對 staged diff，完成單一 topic commit、push、Draft PR 並讀回。 | 單一 topic 完成差異核對。建議訊息為 `feat(pr-write): 支援重新開啟單一 PR 審閱對話`。推送、Draft PR 與 PR Lens 實際結果由交付回報承接。 |
| UR-H01 | pending | Human | 審閱以 `dev` 為目標的 Draft PR。 | 待 UR-D01。 |

## Blockers

目前無已確認功能 blocker。獨立 Tester 初次發現兩項 SwiftLint 問題，修正後完整重跑通過。若受限路徑、驗收或授權條件出現差異，依執行計畫對應停點處理。

## 本機審閱證據

- Archify 繁中 sequence 與英文 viewer 位於 `.build/topic-evidence/github-pr-review-thread-unresolve/archify/desktop/sequence.html`。Showcase 9/9、0 錯誤、0 警告。四種桌面尺寸均通過，已目視最小及最大尺寸的明暗四張截圖。HTML SHA-256 為 `f23bd097cecad1ae9084db06f25bd5c7df427c758cf6b17dd3679e3c10218a7e`。
- Floorplan 於功能工作樹的 ignored `floorplan/index.html` 提供本機預覽。保留 3 條既有流程，加入 Unresolve 流程與 2 張 Recent work 卡片。掃描 1,383 份程式檔、零未分配與零高嚴重度項目。仍有既有 Reader 分組與描述缺口。掃描器未辨識驗證工具的 server routes，因此該項 endpoint 登入檢查無資料。
- Graphify 0.9.73 可執行，未找到對應基線的圖。已以 `rg`、Swift 與固定 schema 核對 `unresolve`、`fetch`、`perform` 及 `viewerCanUnresolve`。
- PR Lens 待交付時以實際 base／head 與 PR 資訊產製本機審閱圖。

~~~text
PRReviewThreadResolver.unresolve
├─ 無效輸入或查詢前取消 → 未送出
└─ GitHubGraphQLServing.fetch 一次
   ├─ 查核不足、身分不符、權限不足或送出前取消 → 未送出
   ├─ 同一對話已未解決 → 原已未解決
   └─ 同一對話已解決且有權限 → GitHubGraphQLServing.perform 一次
      └─ 核對收據及拒絕證據 → 已確認、明確拒絕或待核對
~~~

## Human Check

Human 已核准對話版計畫及獨立工作樹實作。檢查通過及獨立審查無重大問題後，已授權依單一 topic 的 staged diff 完成單一 commit、push 及 Draft PR。讀回 Draft PR 後交 Human Review。
