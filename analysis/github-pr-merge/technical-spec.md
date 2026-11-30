# 直接合併單一 PR｜技術規格

## 入口與資料流

在 `RivetPRWriteGitHub` 提供 `package PRMerger.merge(_:)`，注入同一個 `GitHubGraphQLServing`。Request 必須提供 `pullRequestID`、`expectedHeadOid` 及型別化的 `.merge`、`.squash` 或 `.rebase`。ID 與 OID 必須非空且不含空白或控制字元，保留原始 UTF-8。呼叫端供應 GitHub 回傳的完整 OID。

1. 驗證輸入並檢查取消。以 `PullRequestMergePreflight` 的 `node(id:)` 呼叫一次 `fetch`。查核須來自伺服器，核對節點型別、ID、`state` 與 `merged`，兩個狀態欄位一致顯示已合併即回原已合併。
2. 須為 `OPEN`、非 Draft，且 `headRefOid` 與原始 OID 相符。排除具有 merge queue 的 base branch、已加入 queue 的 PR 與 stack 成員。接受 `CLEAN`、`HAS_HOOKS`、`UNSTABLE`。再查 `MERGE` 對應的 `mergeCommitAllowed`、`SQUASH` 對應的 `squashMergeAllowed` 或 `REBASE` 對應的 `rebaseMergeAllowed`。所選旗標須可採信且為 true。必要資料不可採信時零次 mutation。
3. 提交前再檢查取消。呼叫一次 `perform`，`MergePullRequest` 帶三個 non-null 變數，且保留呼叫端原始 `expectedHeadOid`。既有 `POST /graphql`、Bearer 與明確 HTTP 401 後至多一次認證復原由共用 client 提供。
4. 寫入時由 GitHub 核對 head、權限、分支規則及必要檢查。GraphQL input 沒有禁止繞過的參數。狀態查核只排除當時已知阻擋，且與寫入有時間差。 [GitHub 欄位](https://docs.github.com/en/graphql/reference/pulls#pullrequest) · [mutation input](https://docs.github.com/en/graphql/reference/pulls#mergepullrequestinput)

## 結果與證據

- `confirmed` 須為伺服器收據、原 PR ID 與 `merged == true`。與必要路徑不相交且格式有效的 GraphQL errors 可忽略。無效、缺席、必要路徑或其祖先／子路徑的 error 使證據不足。
- `alreadyMerged` 須有可信且一致的 PR 身分及合併狀態。資格不足時回 `notSubmitted`，其中可信 head 不符回 `.headChanged`。
- `rejected` 用於終止認證拒絕，或 payload 缺席且 `mergePullRequest` 根欄位結構化 errors 一致證明拒絕。沿用 `UNAUTHORIZED`、`FORBIDDEN`、`NOT_FOUND`。版本變更使用已觀察的完整訊息 `Head branch was modified. Review and try the merge again.`，要求缺席 payload、根路徑及一致證據。泛用錯誤碼、裸 HTTP 409／422 與訊息片段不夠。 [公開 GitHub CLI 執行紀錄](https://gist.github.com/rh-operator-bundle-bot/b22d16d7156fb236d1718e14d2ca6934)
- `needsVerification` 用於 `perform` 後缺少可信收據或拒絕證據。包含逾時、斷線、取消、空或不符收據及矛盾錯誤。Adapter 無自動回讀或重送，呼叫端先讀回同一 PR。
