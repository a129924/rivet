# E028 · Inbox Needs Review

獨立 macOS 驗證 App。初始顯示「我開的 PR」，可切到 **Needs Review** 查看受控資料中直接指派給同一帳號的 open PR。自查沿用正式來源，Needs Review 重用 E019 的查詢 adapter。兩個檢視共用正式清單和列，各自保存清單與選取。 [執行計畫](../../plan/pr-inbox-i3-needs-review-verification/pr-inbox-i3-needs-review-verification.plan.md)

## 建置與測試

使用含 E028 的完整 repository checkout、根套件 pins 與本機 Apollo SwiftPM cache。可用 APOLLO_CACHE_SOURCE 指定含既有 pin 的 Apollo bare repository。

~~~sh
bash experiments/E028/scripts/verify.sh test
bash experiments/E028/scripts/verify.sh regression
app="$(bash experiments/E028/scripts/verify.sh build)"
open "$app"
~~~

## 原生驗收

1. 核對「我開的 PR」的兩列，含一筆合格的自查草稿。切到 Needs Review，核對 alice/core #42、bob/ui #42 和 sample/docs #7 的標題與識別。
2. 選取 bob/ui #42，選「第二頁成功並重排」並按「重新整理」。第二頁等待期間保留完整舊清單。繼續第二頁後，仍選取移至第三列的 bob/ui #42。
3. 改選「撤回已選 PR 的指派」並刷新。bob/ui #42 離開清單，選取移到第一列 alice/core #42。
4. 刷新「空清單」驗證清單與選取清除，刷新「查詢失敗」驗證無舊資料時的錯誤。載入「混合審閱關係」後刷新「第二頁失敗」，繼續第二頁並核對舊列與可能非最新提示。
5. 重新整理分頁情境，在等待第二頁時切回「我開的 PR」，再切入 Needs Review。核對兩個檢視各自的選取、狀態和清單。測試另以可控延遲驗證舊成功和失敗都無法發布。
6. 在 940 與 420 pt 視窗核對檢視切換、清單與刷新，並核對無障礙名稱、選取和狀態。

E028 只使用合成 REST 回應。E019 真人狀態仍為未執行。 [驗收紀錄](evidence/acceptance.md)
