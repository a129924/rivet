# I3 · Inbox Draft 徽章驗證需求

讓開發者在 Variant B 原生 Inbox 掃讀自己建立且仍 open 的 PR 時，看見已確認的 `Draft` 徽章，並能用 VoiceOver 辨識徽章與同列 PR。E027 交付受控實驗與採用證據。 [使用者接受的規劃](https://chatgpt.com/space/page_b035df7d89b88191b98c003b56f8e615)

- PR Inbox 決定自查候選與來源順序。GitHub 詳情提供逐筆 Draft 狀態。Presentation 呈現徽章，Presentation Session 管理選取與焦點。
- 詳情歸屬正確且 `draft: true` 時顯示徽章。已確認非 Draft 和未知各自省略徽章，列仍可閱讀與選取。
- 跨 repo 同號依完整識別分開。刷新依本輪候選及詳情更新徽章，保留仍存在的選取。
- 正式採用、讀取策略、篩選、排序、狀態切換及真人 GitHub 補證各留待後續。

[技術規格](technical-spec.md) · [執行計畫](../../plan/pr-inbox-i3-draft-badge-verification/pr-inbox-i3-draft-badge-verification.plan.md)
