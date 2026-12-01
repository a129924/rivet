# I3 · Inbox Needs Review 技術規格

## 查詢與實驗邊界

- 在 E019 的 `InboxSearch` target 加入實驗專用公開工廠，輸出既有 `ReviewRequestSource` port，並宣告 library product。E019 CLI 與 E028 共用原 adapter 實作。Needs Review 經 `PRInboxFacade` 執行 `is:pr is:open user-review-requested:@me`。自查經 `GitHubSelfReviewSource` 與既有自查 Facade。
- Search payload 缺少可再核對直接指派的 reviewer 清單。受控 REST 核對實際查詢，依帶有作者、團隊、提及、指派及開啟狀態的合成資料回傳相應的 Search 內容。E019 的完整分頁、狀態與資料映射規則照原契約適用。
- 兩條查詢皆使用既有 Inbox 結果和來源順序，轉成正式列的呈現資料。不完整回應、後頁錯誤或傳輸錯誤皆為本次讀取失敗。收到完整結果前，當前批次的首批列不發布。 [REST 規格](../../docs/github-api/rest-inbox-discovery.md) · [E019](../../experiments/E019/README.md)

## 原生檢視與刷新

- 使用實驗 App 自有原生雙選項，初始為「我開的 PR」。重用 `PullRequestList`、`PullRequestRow` 及 `InboxListStatus`。既有三選項 Header 留待產品整合。實驗僅呈現及選取列。Needs Review 的空狀態由 E028 提供對應文案。其他狀態及自查空狀態沿用正式狀態元件。
- 每個檢視各自保存完整清單、選取及狀態。切換顯示目標檢視並刷新，手動刷新作用於當前檢視。以請求身分限制發布，離開檢視即淘汰其進行中的請求。新請求可在舊請求仍等待時開始，舊成功或失敗回傳均無法更新當前列、選取、狀態或焦點。共用實驗 session 的既有單檢視呼叫行為維持。
- 使用 owner、repo、number 辨識列。完整成功以單次發布更新清單、狀態及選取。原選取仍在則保留，缺席則回第一列，成功空結果清除選取。首次失敗顯示錯誤，本檢視有可讀的舊清單時保留選取及列並標示可能非最新。
- 在寬窄版核對控制方式、選取及可存取狀態。實際驗證以受控 E028、E019 及相鄰實驗和正式 Inbox／Presentation 回歸為準。真人補證使用獨立核對的正例，本輪先記未執行。 [Header 規格](../pr-inbox-header/technical-spec.md) · [原生互動契約](../../docs/presentation/native-interaction-contract.md)
