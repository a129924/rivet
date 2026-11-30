# 將單一 PR 審閱對話標為已解決

Topic 為 `github-pr-review-thread-resolve`。Human 已核准對話版 processed-plan，授權於獨立工作樹的 `feat/github-pr-review-thread-resolve` 受限實作與條件式交付。查證及執行基線為 `dev` 的 `8b391ecb1e158f3aa437d96cafa78e4db652c3dd`，包含 #112。 [#112 寫入契約](../../docs/architecture/github-pr-graphql-writes.md) · [執行計畫](../../plan/github-pr-review-thread-resolve/github-pr-review-thread-resolve.plan.md)

## 目標與範圍

讓套件內呼叫端對指定 PR 的單一 GitHub 審閱對話執行 Resolve。呼叫端提供已核對的 PR node ID 及 thread node ID。寫入端以本次使用的 GraphQL client 查核 thread 歸屬、是否已解決及可執行的權限，再依伺服器證據回報已確認解決、原已解決、未送出、明確拒絕或待核對。

範圍涵蓋單一 thread 查核、`resolveReviewThread`、結果映射、離線產碼、受控測試與寫入契約回寫。重新開啟、批次 Resolve、留言寫入、合併、產品 UI、Reader／本機狀態同步、資料遷移與真人遠端寫入驗收另屬其他工作。GitHub 擁有遠端狀態，結果待核對時由呼叫端先重新讀取該 thread。 [GitHub thread 欄位](https://docs.github.com/en/graphql/reference/pulls#pullrequestreviewthread) · [GitHub Resolve mutation](https://docs.github.com/en/graphql/reference/pulls#resolvereviewthread)

## 驗收條件

- 無效識別、查核未完成、可信的 PR／thread 不符、尚未解決且未獲 Resolve 權限，或進入 `perform` 前取消，均為零次 mutation，且有可辨識的未送出原因。
- 伺服器查核確認同一 PR／thread 已解決時，回報原已解決且 mutation 為零次。確認尚未解決且有權限時才提交一次，成功收據必須同時核對兩個 ID、`isResolved == true` 及必要欄位的 GraphQL error paths。
- 依 #112 的證據界線分辨明確拒絕與待核對。空或不可採信收據、送出後中斷均待核對。Adapter 單次操作最多一次 `perform`，待核對後交由呼叫端處理。
- 以 RT01–RT04 驗證套件入口、呼叫次數、所有結果、#112 回歸與固定 schema 的離線再生成。 [技術規格](technical-spec.md) · [執行計畫與測試](../../plan/github-pr-review-thread-resolve/github-pr-review-thread-resolve.plan.md)

## 研究與已知限制

固定 Reader schema 與 GitHub 公開 reference 都列出 `PullRequestReviewThread` 的 node ID、所屬 PR、`isResolved` 及 `viewerCanResolve`。查核與提交之間，GitHub 權限與狀態可能變動。提交後以 mutation 收據或明確拒絕判定此次操作。讀取與收據皆經既有 Bearer 認證與 client 的 HTTP `401` 復原。程式碼可獨立回退，已發生的遠端狀態變更需要後續操作。 [技術規格](technical-spec.md) · [GitHub thread 欄位](https://docs.github.com/en/graphql/reference/pulls#pullrequestreviewthread)
