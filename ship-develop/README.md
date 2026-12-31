# ship-develop

給 Claude Code CLI 使用的自訂 skill。你給它一個 issue 或需求，它會從拉最新程式一路做到推上開發分支，再打開 Chrome 檢查測試區，最後回報結果。

## 為什麼做這個 skill

我之前試過用 Claude Duet 幫我規劃開發流程，大致是這樣：

1. Claude Duet 找出要補的洞，或由我決定，或已經有 issue
2. 確認 issue 有驗收清單
3. Claude Code CLI 讀程式碼，用 Plan mode 排計畫
4. Claude Code CLI 改程式，推到 GitHub
5. CI 自動檢查，沒過就退回 Claude Code CLI 修
6. CI 過了才部署到測試環境
7. Claude in Chrome 只看 issue 驗收畫面，過的打勾，沒過的在 issue 留言附截圖
8. Claude Code CLI 照留言修正再推；方向錯了才重新規劃，同一項兩次沒過就換我看
9. 全部打勾後，我自己推正式環境

流程本身沒問題，麻煩的是中間的來回：

- 在不同工具之間一直授權
- 要把 CLI 的 session 貼過去
- 還要把檢查內容貼給 Chrome，然後等來等去

所以我把它收成一個指令：在同一個 Claude Code CLI 對話裡改程式、推上開發分支、用 Chrome 檢查測試區，沒過就接著修。需要登入、改平台設定，或同一項修了兩次還是沒過時，才停下來找我。正式環境一樣由我自己推。

## 安裝

把 `SKILL.md` 放到：

```
~/.claude/skills/ship-develop/SKILL.md
```

Windows 是 `%USERPROFILE%\.claude\skills\ship-develop\SKILL.md`。放好後開新對話。`SKILL.md` 不用修改，之後更新直接覆蓋就好。

## 設定（選用）

不設定也能用，它會自己找，找不到再問你。想少問幾次，或某個專案有特別規則時再設定。

**專案設定**：把 [`ship-develop.example.md`](ship-develop.example.md) 複製到專案的 `.claude/ship-develop.md`，填需要的欄位。

- 只放在你的電腦，不進版控。執行時若發現還沒被 git 忽略，會加到這個 repo 的 `.git/info/exclude`，不會動到專案的 `.gitignore`
- 每個人、每個專案各自設定。重新 clone 後要再放一次；`git worktree` 會讀主工作目錄的那份
- 只能補充做法或增加限制，不能放寬規則，例如不能設定成推送 `main`
- 不要放金鑰或帳號密碼
- 裡面的網址不會寫進 issue 留言、commit 或日誌，推送和留言前會自動檢查；專案公開文件本來就有的網址不算

**repo 根目錄**：想在任何資料夾都能用名稱指定 repo，就建立 `~/.claude/ship-develop.md`，寫上 repo 都放在哪（可以多行）：

```markdown
- repo 根目錄：~/projects
```

沒有這個檔案時，會用目前的 repo，或找同層與目前資料夾底下名稱相符的 repo，找不到就問你。

## 需求

- Claude Code CLI、git（Windows 要有 Git Bash，部分檢查用 bash 執行）
- 模型建議用 Sonnet 以上。測試時較小的模型比較容易跳過檢查
- 能讀寫 issue 的工具，例如已登入的 GitHub CLI（`gh`）或 GitHub MCP server
- 選用：Claude in Chrome 擴充功能，用來直接檢查測試區與操作平台設定

## 使用

先保持 Chrome 開著，用 `claude --chrome` 啟動，再輸入：

```
/ship-develop <專案名稱> <issue 編號或需求>
```

- `/ship-develop demo-project #1`
- `/ship-develop demo-api 新增健康檢查 API`

**開 issue 時，建議寫「做完應該看到什麼」**，例如「送出後出現『已收到你的報名』」。沒寫的話，它會用程式原有的字或自己擬一句，再請你確認；連該怎麼處理都看不出來時，會先停下來問。

**第一次用，建議先試跑**，加上 `--dry-run` 只會查看和規劃，不改檔案、不 commit、不推送：

- `/ship-develop --dry-run demo-project #1`

它會列出要改的內容、會推到哪裡、會觸發什麼，以及要先決定的事。你看完同意後，才會正式執行。

它只能手動輸入，Claude 不會自己啟動。

**執行期間，不要在同一個資料夾改檔案或切分支**，你寫一半的內容可能會混進 commit。要同時工作，請另外 clone 一份。同時開多個 CLI 時也一樣，每個各用自己的 clone 或 `git worktree`，共用資料夾會互相擋住，改動也會混在一起。

## 實際操作步驟

以下是兩個實際跑過的例子。截圖已去識別化，灰色塊上的文字是遮蔽後加上的說明；和流程無關的段落已裁掉。

### 範例一：改程式的 issue

這個 issue 有三個畫面問題：德文按鈕被截斷、分頁列超出版面、直接改網址時畫面沒更新。

#### 1. 輸入指令

用 `claude --chrome` 啟動後輸入指令。它會先讀 repo 和 issue，再準備能重現問題的環境。

![輸入指令後讀取 issue 並準備環境](docs/images/code-01-run-command.jpg)

#### 2. 重現問題、找出原因

先重現再修改。這次找到的原因和 issue 裡的推測不同。

![重現三個問題並找出根因](docs/images/code-02-root-cause.jpg)

#### 3. 跑測試，通過才推送

![前後端測試通過後提交並推送](docs/images/code-03-tests.jpg)

#### 4. 等測試區更新，用 Chrome 檢查

確認已是新版後才檢查，只看畫面，不按會改資料的按鈕。

![用 Chrome 檢查測試區](docs/images/code-04-chrome-check.jpg)

#### 5. 回報改了什麼

![修改內容](docs/images/code-05-report.jpg)

#### 6. 回報檢查結果

檢查方式和 issue 要求不同的地方，也會寫出來。

![逐項檢查結果](docs/images/code-06-results.jpg)

另外發現的問題只回報，不會順手一起改，issue 也不會自己關閉。

![另外發現但沒有修改的問題](docs/images/code-07-not-changed.jpg)

### 範例二：只改平台設定的 issue

不用改程式，所以沒有測試、版本號和推送。

#### 1. 用 `claude --chrome` 啟動

![在終端機輸入 claude --chrome](docs/images/01-start-claude-chrome.jpg)

#### 2. 輸入指令

它會先讀 repo 和 issue，判斷這次要做什麼。

![輸入 /ship-develop 後讀取 issue 並準備 Chrome](docs/images/02-run-command.jpg)

#### 3. 查看現有設定

直接在 Chrome 開後台，這時只看不改。需要登入時會停下來，由你自己登入。

![用 Chrome 查看平台的現有設定](docs/images/03-check-settings.jpg)

#### 4. 列出要改的內容

每一項都有原本的值、要改成的值、影響和還原方式。

![列出要改的內容表格](docs/images/04-review-changes.jpg)

#### 5. 等你同意

說明這次不做什麼，你同意後才會動手。

![詢問是否同意修改](docs/images/05-ask-approval.jpg)

#### 6. 回報檢查結果

改完後檢查測試區，逐項列出結果。

![測試區檢查結果](docs/images/06-report.jpg)

沒驗證和還沒完成的部分也會列出來。

![沒驗證與還沒完成的部分](docs/images/07-not-verified.jpg)

## 授權範圍

**輸入這個指令，就代表你同意它 commit 並直接推送到開發分支，不會開 PR。** 團隊若規定要走 PR，請先修改流程。

| 會做 | 不會做 |
|---|---|
| commit 並推送到開發分支 | 推送或合併 `main`／`master` |
| 在 issue 留言記錄結果 | 關閉 issue |
| 你同意後建立新 issue | 沒問過就建立 issue |
| 你逐項同意後，用 Chrome 改測試區的平台設定 | 沒問過就改部署平台或 DNS 設定 |
| 在測試區檢查 | 開正式區檢查 |
| | 強制推送 |

這些是寫給 Claude 的指示，不是技術上的強制限制。重要分支請另外設定 branch protection。

## 流程

![/ship-develop 流程圖：八個步驟，測試區檢查沒過會退回修改，最多兩次](docs/images/ship-develop-flow.png)

1. **拉最新進度**：讀專案設定檔（有的話），決定分支（`develop` → `dev` → 都沒有就問），本機有還沒推的 commit 就停下來問，確認測試區網址、推送會觸發什麼，以及要記錄在哪
2. **修改**：找對應的 issue，只改範圍內的事。改檔案前先印出檢查清單（做完應該看到什麼、依據是什麼），以 issue 寫的為準；該怎麼處理不清楚就先問
3. **驗證**：跑測試與 build，沒過就不推送
4. **記錄並推送**：寫紀錄、更新版本號、檢查沒有夾帶金鑰和設定檔裡的網址，並確認推上去的就是審過、測過的版本
5. **檢查測試區**：部署最多等 10 分鐘，超過就回報。有 Chrome 就直接檢查，沒有就給檢查清單；看到預期的文字或變化才算通過；沒有網頁的給 log／API 確認步驟。需要改平台設定時，先列出要改的內容，你同意後才儲存
6. **回報**：每項「通過／不通過／無法確認」，以及哪些沒驗證。順手發現的問題（包含資安問題）只在這裡告訴你，不寫進 issue

完整規則請看 [`SKILL.md`](SKILL.md)。

## 版本

目前版本：0.5.4。「改程式並推送」和「只改平台設定」的流程在 0.2.0 都實際跑過一次；之後新增的規則只在本機假專案跑過完整流程，還沒用在真實專案，建議先用小 issue 試。

- [版本紀錄](CHANGELOG.md)
- [開發日誌](docs/devlog/)

## 授權

[MIT](../LICENSE)

## 聯絡

jouhsing：<seed006619@gmail.com>
