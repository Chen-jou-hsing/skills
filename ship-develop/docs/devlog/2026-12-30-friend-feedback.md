# 2026-12-30 依朋友試用的建議補規則

## 原因

朋友看過 `SKILL.md` 後列出 7 個沒寫清楚的地方。最重要的是本機有還沒推的 commit 時，`git status` 和 `git pull --ff-only` 都會通過，照字面執行會一起推上去。

朋友另外讓沒看過分析的子代理實跑一次，它有自己發現並停下來。所以這是規則的缺口，不代表一定會出事；補上後就不必靠 Claude 自己判斷。

## 決策

| 問題 | 做法 | 理由 |
|---|---|---|
| 沒推的 commit 會一起推上去 | pull 後檢查 `origin/<開發分支>..HEAD`，有輸出就詢問 | 可能是還沒做完的內容 |
| 選到遠端已刪除的分支 | 用 `git ls-remote` 判斷，並加上 `--prune` | 直接看遠端，不受本機舊紀錄影響 |
| single-branch clone 看不到 `develop` | 用 `git remote set-branches origin '*'` 補抓 | 只查遠端還不夠，本機要有那個分支才能切換 |
| 沒寫測試區網址去哪找 | issue → `CLAUDE.md` → `README.md` → 詢問 | 猜錯可能會開到正式區 |
| 等部署沒有上限 | 最多 10 分鐘 | 部署失敗時不會一直等 |
| 沒寫怎麼整合遠端的新 commit | rebase | 自己的 commit 還沒推，不需要強制推送 |
| 第二輪的規則不清楚 | 再加一次 patch，補在同一篇日誌 | 版本號不同才能確認測試區已更新 |

## 沒選的做法

- **`git remote set-branches --add origin <開發分支>`**：原本追蹤的分支若已在遠端刪除，`git fetch --prune` 會直接失敗，所以改抓全部分支。

## 驗證結果

在暫存 repo 實際執行過以下情況，結果符合預期：

- 只 clone `main` 時，能找到並切換到開發分支
- 遠端 `develop` 刪除後，會改用 `dev`
- 有沒推的 commit 時，`git status` 和 `git pull --ff-only` 都通過，新的檢查能列出來
- 遠端有新 commit 時，rebase 後可以直接推送，不需要強制推送

## 沒驗證的部分

- 新規則還沒有用真實的 issue 從頭到尾跑過
- 部署超時、測試區網址找不到、第二輪推送，以及 rebase 發生衝突的情況
