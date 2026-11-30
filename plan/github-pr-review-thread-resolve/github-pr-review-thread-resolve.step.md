# 單一 PR 審閱對話 Resolve 步驟帳本

最後更新 2026-11-30。分支 `feat/github-pr-review-thread-resolve`，基線 `8b391ecb1e158f3aa437d96cafa78e4db652c3dd`。目前 phase 為交付，當前步驟 `RT-D01`，狀態 `pending`。Human 已核准對話版計畫及條件式交付。

| ID | 狀態 | Owner role | 完成條件 | 驗證證據 |
| --- | --- | --- | --- | --- |
| RT-P01 | completed | Plan-Creator | 在指定 feature worktree 寫入並讀回同 slug 四份正式文件，於暫存區校準預計產碼清單。 | 四份規劃文件已寫入並讀回。Apollo CLI 2.1.2 校準為 350→353 份 Swift，新增兩份 operation 及一份 payload object，修改 `SchemaMetadata`，零刪除。 |
| RT-P02 | approved | Plan-Reviewer | 獨立審查實際四檔、九欄、技術契約、RT01–RT04、授權條件與停點，回明示 verdict。 | 獨立 Plan-Reviewer 明示 `approved`，無必須修正的發現。 |
| RT-I01 | completed | Implementer | 實作套件入口、查核及 mutation，完成離線產碼、受控測試與長期文件回寫。 | 代表性測試於實作前因缺少操作行為出現 3 項斷言失敗。實作後 7 項 resolver 測試全數通過。 |
| RT-T01 | completed | Tester | 獨立執行 RT01–RT04，核對離線產碼、回歸與最終差異。 | RT01–RT03 通過。RT04 的 SwiftPM 668 項／82 suites、SwiftFormat、正式 SwiftLint hook、離線產碼與 Git 差異均通過。裸 SwiftLint 全掃描有與基線相同的歷史診斷，詳見證據。 |
| RT-R01 | approved | Reviewer | 依據實際差異及 Tester 證據完成獨立成果審查，回明示 verdict。 | 獨立 Reviewer 核對原始 ID、回應證據、取消、呼叫次數、九欄路徑及 Tester 結果，明示 `approved`，無產品回修。 |
| RT-D01 | pending | Implementer | 授權條件成立時核對 staged diff，完成單一 topic commit、push、Draft PR 與讀回。 | 建議 commit message 為 `feat(pr-write): 支援將單一 PR 審閱對話標為已解決`。推送、Draft PR 與 PR Lens 實際結果由交付回報承接。 |
| RT-H01 | pending | Human | 審閱以 `dev` 為目標的 Draft PR。 | 待 RT-D01。 |

## Blockers

本題無已確認 blocker。超出允許路徑或已鎖定範圍的差異，依執行計畫停點處理。

## 證據

- 獨立 Tester 親跑 668 項 SwiftPM 測試，含 7 項 Resolve、Files Viewed、Reader 及共用 client HTTP `401` 回歸。Apollo 2.1.2 使用固定 schema SHA-256 `a70103efc655a6b81afa69cdbce8b27d90d8202270b19ea54130e95c650047b7` 離線重生 353 份 Swift，逐檔一致。差異為新增 10 檔、修改 4 檔、零刪除。
- `scripts/check-swiftlint.sh` 掃描 978 檔、零違規。裸 `swiftlint lint --strict --no-cache` 在隔離基線及 feature worktree 均回報相同的 511 項歷史診斷，逐條比對無新增或移除。SwiftFormat 和 Git 空白檢查通過。
- Archify 繁中 sequence 與英文 viewer 位於 feature worktree 的 `.build/topic-evidence/github-pr-review-thread-resolve/archify/sequence.html`。Showcase 9/9、0 錯誤、0 警告，四種桌面尺寸通過，已目視最小及最大尺寸的明暗四張截圖。HTML SHA-256 為 `3af58f6ffccb9277ed91769843cc6d6d39450edb05c60b790f73c87d91b3e6c6`。
- Floorplan 已更新 feature worktree 的 ignored 副本，保留三條既有 flow，新增 Resolve flow 並目視核對三張 Recent work 卡片。掃描零未分配檔及零高風險項，仍有既有 Reader 分組警告和歷史檔案描述缺口。
- Graphify CLI 0.9.73 已核對，未找到對應版的 Graphify graph。使用定向搜尋、Swift 與固定 schema 追查查核及提交呼叫。PR Lens 以實際提交的 base／head 產製本機變更圖。

~~~text
PRReviewThreadResolver.resolve
├─ 無效輸入或查詢前取消 → 未送出
└─ GitHubGraphQLServing.fetch 一次
   ├─ 查核不足、身分不符、權限不足或取消 → 未送出
   ├─ 同一對話已解決 → 原已解決
   └─ 同一對話未解決且有權限 → GitHubGraphQLServing.perform 一次
      └─ 核對收據 → 已確認、明確拒絕或待核對
~~~

## Human Check

Human 已授權獨立工作樹受限實作。驗收及獨立成果審查無重大問題且 staged diff 符合受限單一 topic 時，授權直接執行單一 commit、push 與開 Draft PR。讀回 Draft PR 後交回 Human Review。真人遠端寫入、合併、發布及後續 topic 各有獨立邊界。 [執行計畫](github-pr-review-thread-resolve.plan.md)
