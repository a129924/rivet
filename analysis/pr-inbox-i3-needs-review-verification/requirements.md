# I3 · Inbox Needs Review 需求

## 目標

在獨立的原生 macOS 驗證 App，開發者可由「我開的 PR」切到 **Needs Review**，讀取目前帳號可見、仍開啟且 GitHub 直接要求自己審閱的 PR。驗證從既有搜尋程式碼到正式清單元件的完整唯讀流程。

## 範圍

- Needs Review 接收跨作者與跨 repository 的直接指派。僅有團隊指派、僅有個人提及、撤回指派與已關閉的 PR 從相應的完整搜尋結果排除。自查呈現目前帳號建立的 open PR，包含符合條件的 Draft。
- 使用者可手動刷新當前檢視。完整成功後依來源順序更新，保留仍存在的選取，原列消失時選第一列，成功零筆時清除選取。讀取失敗依本檢視有無完整舊清單呈現錯誤或可能非最新。
- 兩個檢視各自保存狀態與選取。已離開檢視或已被新請求取代的回應無法發布列、選取、狀態或焦點。
- 本輪交付只涵蓋獨立受控實驗。正式 App 與 Header 接線、正式 adapter 採用、Mentioned、All 聚合、團隊審閱列入、通知、寫入、排序及持久化另行處理。

## 驗收

NR-01～NR-05 以受控 REST、正式查詢路徑、原生清單與回歸測試驗證。受控反例支持查詢組裝與上屏流程。真人驗證為 NR-06，需另獲授權、有既存 OAuth 工作階段和獨立核對的 open／直接指派正例。缺前置時記為未執行，受控成果仍可獨立評估。正式 adapter 採用依 E019 的真人判準另行審查。

主要 Bounded Context 為 PR Inbox。GitHub 定義直接指派語意，Inbox 負責候選與完整結果，Presentation Session 管理檢視、選取與焦點。 [PR Inbox 契約](../../docs/architecture/bounded-contexts/pr-inbox.md) · [E019](../../experiments/E019/README.md) · [驗收對照](../../plan/pr-inbox-i3-needs-review-verification/pr-inbox-i3-needs-review-verification.plan.md#testcase)
