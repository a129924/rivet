# GraphQL Write Actions

所有 operation 的 request body 都使用 `POST https://api.github.com/graphql`。本文件是後續能力的官方參考，不授權目前 MVP 實作寫入操作。

最後官方校驗：2026-09-03。

## File Viewed

| Operation | 重要輸入 | 成功結果 | 認證／權限 | 狀態 | 官方來源 |
| --- | --- | --- | --- | --- | --- |
| `markFileAsViewed` | `pullRequestId`、`path` | mutation field `markFileAsViewed` 為 nullable；其 `MarkFileAsViewedPayload.pullRequest` 亦為 nullable 的更新後 PR。 | GitHub 要求有效 token 且可存取目標 repository；reference 未列出 operation-specific fine-grained permission。 | 套件內入口 | [mutation/payload](https://docs.github.com/en/graphql/reference/pulls#markfileasviewed)、[input](https://docs.github.com/en/graphql/reference/pulls#markfileasviewedinput)、[transport/auth](https://docs.github.com/en/graphql/guides/introduction-to-graphql#discovering-the-graphql-api) |
| `unmarkFileAsViewed` | `pullRequestId`、`path` | mutation field `unmarkFileAsViewed` 為 nullable；其 `UnmarkFileAsViewedPayload.pullRequest` 亦為 nullable 的更新後 PR。 | GitHub 要求有效 token 且可存取目標 repository；reference 未列出 operation-specific fine-grained permission。 | 套件內入口 | [mutation/payload](https://docs.github.com/en/graphql/reference/pulls#unmarkfileasviewed)、[input](https://docs.github.com/en/graphql/reference/pulls#unmarkfileasviewedinput)、[transport/auth](https://docs.github.com/en/graphql/guides/introduction-to-graphql#discovering-the-graphql-api) |

套件內提供單檔標記與取消入口。呼叫端提供已核對的 PR node ID 和檔案原始路徑。同一 PR 的收據確認 GitHub 接受本次操作，當下逐檔狀態可由既有讀取取得。回應缺少可驗證收據或明確拒絕時，交付結果待核對。 [套件契約](../architecture/github-pr-graphql-writes.md)

## Review Thread Resolution

| Operation | 重要輸入 | 成功結果 | 認證／權限 | 狀態 | 官方來源 |
| --- | --- | --- | --- | --- | --- |
| `resolveReviewThread` | `threadId` | mutation field `resolveReviewThread` 為 nullable；其 `ResolveReviewThreadPayload.thread` 亦為 nullable 的更新後 thread。 | GitHub 要求有效 token 且可存取目標 repository；呼叫前 `PullRequestReviewThread.viewerCanResolve` 必須為 true。reference 未列出 operation-specific fine-grained permission。 | 套件內入口 | [mutation/payload](https://docs.github.com/en/graphql/reference/pulls#resolvereviewthread)、[input](https://docs.github.com/en/graphql/reference/pulls#resolvereviewthreadinput)、[thread capability](https://docs.github.com/en/graphql/reference/pulls#pullrequestreviewthread)、[transport/auth](https://docs.github.com/en/graphql/guides/introduction-to-graphql#discovering-the-graphql-api) |
| `unresolveReviewThread` | `threadId` | mutation field `unresolveReviewThread` 為 nullable；其 `UnresolveReviewThreadPayload.thread` 亦為 nullable 的更新後 thread。 | GitHub 要求有效 token 且可存取目標 repository；呼叫前 `PullRequestReviewThread.viewerCanUnresolve` 必須為 true。reference 未列出 operation-specific fine-grained permission。 | 套件內入口 | [mutation/payload](https://docs.github.com/en/graphql/reference/pulls#unresolvereviewthread)、[input](https://docs.github.com/en/graphql/reference/pulls#unresolvereviewthreadinput)、[thread capability](https://docs.github.com/en/graphql/reference/pulls#pullrequestreviewthread)、[transport/auth](https://docs.github.com/en/graphql/guides/introduction-to-graphql#discovering-the-graphql-api) |

`threadId` 是 `PullRequestReviewThread.id`，不是 REST inline comment id。

套件入口會用 PR node ID 與 thread ID 查核歸屬。GitHub 已確認解決時回傳收據，查核已解決時不送出 mutation，結果未知時由呼叫端重新讀取該 thread。 [套件契約](../architecture/github-pr-graphql-writes.md#單一審閱對話-resolve)

Unresolve 使用同一套件入口查核 PR 與 thread 歸屬。已未解決時直接回報既有狀態。仍已解決時須先確認 `viewerCanUnresolve`，成功收據確認同一 thread 已重新開啟。 [套件契約](../architecture/github-pr-graphql-writes.md#單一審閱對話-unresolve)

## Merge Pull Request

| 項目 | 定義 |
| --- | --- |
| 狀態 | 後續寫入 |
| Operation | `mergePullRequest` |
| 重要輸入 | `pullRequestId`、`expectedHeadOid`、`mergeMethod` |
| merge method gate | `mergeMethod` 為 `MERGE`、`SQUASH` 或 `REBASE`；呼叫前分別確認 `Repository.mergeCommitAllowed`、`squashMergeAllowed` 或 `rebaseMergeAllowed` 為 true。 |
| 成功結果 | mutation field `mergePullRequest` 為 nullable；其 `MergePullRequestPayload.pullRequest` 亦為 nullable 的已合併 PR。 |
| 併發安全 | 若提供 `expectedHeadOid`，PR head OID 必須相符才允許 merge。以目前 `headRefOid` 作為輸入及失敗後重新載入，皆是未來 Rivet UX policy。 |
| 認證／權限 | 有效 token 與 repository read access 並不足夠；呼叫者必須具備 GitHub 允許合併該 PR 的寫入權限。fine-grained token 的 REST merge reference 要求 `Contents` permission（write）；`viewerCanMergeAsAdmin` 僅表示可略過 branch protection 並立即 merge。 |
| 官方來源 | [merge mutation/payload/input](https://docs.github.com/en/graphql/reference/pulls#mergepullrequest)、[MergePullRequestInput](https://docs.github.com/en/graphql/reference/pulls#mergepullrequestinput)、[PullRequest merge method enum](https://docs.github.com/en/graphql/reference/pulls#pullrequestmergemethod)、[Repository merge settings](https://docs.github.com/en/graphql/reference/repos#repository)、[PullRequest viewerCanMergeAsAdmin](https://docs.github.com/en/graphql/reference/pulls#pullrequest)、[REST merge permission](https://docs.github.com/en/rest/pulls/pulls#merge-a-pull-request)、[GraphQL transport](https://docs.github.com/en/graphql/guides/introduction-to-graphql#discovering-the-graphql-api) |

REST 替代方案為 `PUT /repos/{owner}/{repo}/pulls/{pull_number}/merge`，可帶 `sha` 與 `merge_method`；後續實作 topic 才選定 protocol 與 UX。

## Sources

- [GraphQL Pull requests mutations](https://docs.github.com/en/graphql/reference/pulls)
- [Merge a pull request](https://docs.github.com/en/rest/pulls/pulls#merge-a-pull-request)
