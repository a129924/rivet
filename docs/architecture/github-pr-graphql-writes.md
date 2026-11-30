# GitHub PR GraphQL 寫入

套件內的 **RivetPRWriteGitHub** 提供 GitHub PR 寫入入口、GraphQL operations 與操作結果。呼叫端注入已就緒的 `GitHubGraphQLServing`。共用 client 負責 Bearer 與明確 HTTP `401` 後最多一次的認證復原。PR Reader 繼續供應讀取資料。 [PR Reader](bounded-contexts/pr-reader.md) · [API Catalog](../github-api/graphql-write-actions.md)

## 單檔標記與取消已讀

`PRFileViewedWriter.setViewed(_:)` 接受呼叫端已核對的 PR node ID、原始路徑和 `mark` 或 `unmark`。入口保留路徑的 UTF-8 原始字面。若呼叫端已知檔案清單換版，應先重新核對。GitHub 的 viewed mutations 以 PR ID 與路徑定位目標，呼叫端核對到 GitHub 執行寫入之間仍可能發生版本變更。 [GitHub markFileAsViewed](https://docs.github.com/en/graphql/reference/pulls#markfileasviewed) · [GitHub unmarkFileAsViewed](https://docs.github.com/en/graphql/reference/pulls#unmarkfileasviewed)

| 結果 | 證據 |
| --- | --- |
| 已接受 | 伺服器回傳同一 PR 的 ID，必要收據欄位未受 GraphQL errors 影響。 |
| 未送出 | 呼叫端輸入無效，或 adapter 在進入 `perform` 前觀察到取消。 |
| 明確拒絕 | 明確認證拒絕，或者 mutation payload 缺席且根欄位的結構化錯誤一致指向拒絕。 |
| 待核對 | 空 payload、PR 不符、必要收據欄位有不確定性，或提交後只取得取消、斷線等不足以確認的證據。 |

Adapter 對單次動作最多呼叫一次 `perform`。要確認當下逐檔三態，呼叫端或後續工作流可另行使用 [Files Viewed 讀取](bounded-contexts/pr-reader.md#github-graphql-files-viewed-讀取)。

## 單一審閱對話 Resolve

`PRReviewThreadResolver.resolve(_:)` 接受呼叫端提供的 PR node ID 與 GraphQL `PullRequestReviewThread.id`。兩個 ID 採原始 UTF-8 比對。Adapter 使用同一 client 查核 thread 類型、PR 歸屬及 `isResolved`。確認已解決時直接回報既有狀態，尚未解決時須確認 `viewerCanResolve == true` 才能提交。 [GitHub thread 欄位](https://docs.github.com/en/graphql/reference/pulls#pullrequestreviewthread)

| 結果 | 證據 |
| --- | --- |
| 已確認解決 | GitHub 回傳同一 PR 與 thread，`isResolved == true`，且必要收據欄位未受 GraphQL errors 影響。 |
| 原已解決 | 查核確認同一 PR 的指定 thread 已解決，零次 mutation。 |
| 未送出 | 輸入無效、目標不符、查核失敗、權限不足或 Adapter 在 `perform` 前觀察到取消。 |
| 明確拒絕 | 明確認證拒絕，或 mutation payload 缺席且根欄位的結構化錯誤一致指向拒絕。 |
| 待核對 | 已進入 `perform`，但回應缺少可採信的收據或拒絕證據。呼叫端先重新讀取該 thread。 |

Adapter 最多呼叫一次 `fetch` 與一次 `perform`，沿用共用 client 的 Bearer 與 HTTP `401` 認證復原。權限和狀態可能在兩個請求間改變，以 GitHub 的寫入收據確認結果。 [GitHub Resolve mutation](https://docs.github.com/en/graphql/reference/pulls#resolvereviewthread)

## 單一審閱對話 Unresolve

`PRReviewThreadResolver.unresolve(_:)` 沿用同一個 client 與 `Request`。兩個 GraphQL node ID 採原始 UTF-8 比對。Adapter 查核 thread 類型、PR 歸屬與 `isResolved`。同一 thread 已未解決時直接回報既有狀態。仍為已解決時，須確認 `viewerCanUnresolve == true` 才提交。

| 結果 | 證據 |
| --- | --- |
| 已確認重新開啟 | GitHub 回傳同一 PR 與 thread，`isResolved == false`，且必要收據欄位可採信。 |
| 原已未解決 | 查核確認同一 PR 的指定 thread 已未解決，零次 mutation。 |
| 未送出 | 輸入無效、目標不符、查核失敗、權限不足或 Adapter 在 `perform` 前觀察到取消。 |
| 明確拒絕 | 終止認證拒絕，或 payload 缺席且 `unresolveReviewThread` 根欄位的結構化錯誤一致指向拒絕。 |
| 待核對 | 已進入 `perform`，回應缺少可採信的收據或拒絕證據。呼叫端先重新讀取該 thread。 |

Adapter 每次最多呼叫一次 `fetch` 和一次 `perform`。共用 client 負責 Bearer 與明確 HTTP `401` 後的最多一次認證復原。查核後遠端權限或狀態可能變動，以實際 GitHub 回應確認。 [GitHub Unresolve mutation](https://docs.github.com/en/graphql/reference/pulls#unresolvereviewthread)

## 直接合併單一 PR

`PRMerger.merge(_:)` 接受同一次確認中的 PR node ID、已審閱的 head OID 與明確選定的合併方法。Adapter 查核 PR 身分、狀態、head、直接合併資格及 repository 所選方法，再把原始 OID 送入 `mergePullRequest`。GitHub 執行時核對 head，並判定權限、分支規則及必要檢查。 [GitHub 合併輸入](https://docs.github.com/en/graphql/reference/pulls#mergepullrequestinput)

| 結果 | 證據 |
| --- | --- |
| 已確認合併 | 伺服器收據含同一 PR ID、`merged == true`，必要欄位未受 GraphQL errors 影響。 |
| 原已合併 | 查核確認同一 PR 已合併，mutation 零次。 |
| 未送出 | 輸入、身分、狀態、head 或合併方法未通過查核，或提交前取消。 |
| 明確拒絕 | 終止認證拒絕，或 payload 缺席且根欄位有一致的拒絕證據。可信 head 衝突可辨識為版本已變更。 |
| 待核對 | 已進入提交但缺少可信收據或拒絕證據，呼叫端先讀回同一 PR。 |

Adapter 每次最多呼叫一次 `fetch` 與一次 `perform`。提交前後確認 head 已變更時，呼叫端先呈現新版本並取得新的使用者確認。共用 client 沿用 Bearer 與明確 HTTP `401` 後最多一次認證復原。資格查核與遠端寫入之間可能出現狀態變化。 [API Catalog](../github-api/graphql-write-actions.md#merge-pull-request)

## 離線再生成

使用 Apollo iOS 2.1.2 checkout 內的 CLI 與 Reader 固定的 `Schema.graphqls`。下列命令從 repository 根目錄執行，將輸出與已提交的 Swift 比對。若使用獨立 SwiftPM scratch path，將 `rivetswiftpm` 設成該路徑。Reader schema SHA-256 為 `a70103efc655a6b81afa69cdbce8b27d90d8202270b19ea54130e95c650047b7`。

~~~bash
set -e
read_input=Sources/BoundedContexts/PRReader/Infra/GitHub/GraphQL/Schema.graphqls
write_graphql=Sources/RivetPRWriteGitHub/GraphQL
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/Codegen"
tar -xzf "${rivetswiftpm:-.build}/checkouts/apollo-ios/CLI/apollo-ios-cli.tar.gz" -C "$work"
cp "$write_graphql"/Codegen/* "$work/Codegen/"
cp "$read_input" "$work/Codegen/"
(cd "$work/Codegen" && ../apollo-ios-cli generate --path apollo-codegen-config.json)
python3 - "$work/Generated" <<'PY'
from pathlib import Path
import sys

header = (
    b"// swift-format-ignore-file\n"
    b"// swiftlint:disable:next blanket_disable_command\n"
    b"// swiftlint:disable all\n"
)
for path in Path(sys.argv[1]).rglob("*.swift"):
    path.write_bytes(header + path.read_bytes().rstrip(b"\n") + b"\n")
PY
diff -ru "$write_graphql/Generated" "$work/Generated"
~~~
