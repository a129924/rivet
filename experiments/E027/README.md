# E027 · PR Inbox Draft 徽章

以合成資料經正式自查候選查詢、逐筆受控 REST 詳情與原生 SwiftUI 清單驗證 Draft 徽章。共用工作區、刷新與選取由 `InboxExperimentSupport` 提供。

從含 E027 的完整 checkout 執行。建置沿用根套件 pins 和既有 Apollo 快取。快取另有位置時，以 `APOLLO_CACHE_SOURCE` 指向 bare repository。

```bash
bash experiments/E027/scripts/verify.sh test
bash experiments/E027/scripts/verify.sh regression
app="$(bash experiments/E027/scripts/verify.sh build)"
open "$app"
```

初始「混合 Draft 狀態」裡，兩筆 `#42` 只有 `sample/ui #42` 有徽章。比較 940／420 pt 下的列與 VoiceOver，再選取該列。切換「轉為非 Draft 並重排」後重新整理，該 PR 移至第三列，保留選取且省略徽章。先回到初始情境並刷新恢復徽章，再選「詳情失敗並重排」重做。最後切換「候選查詢失敗」比較前後清單與狀態。

[驗收證據](evidence/draft-badge.md) · [執行計畫](../../plan/pr-inbox-i3-draft-badge-verification/pr-inbox-i3-draft-badge-verification.plan.md)
