# daily-handoff

給 Claude Code CLI 使用的自訂 skill。下班前輸入一個指令，它會把這個對話今天做的事寫成一份純文字交接文件，並用 commit 和 issue 核對，讓明天的你或接手的人看完就能繼續。

## 文件內容

1. 明天先做什麼（最多 3 件）
2. 今天完成的
3. 做到一半的
4. 等人決定或等外部的
5. 還沒 commit／還沒推的
6. 測過和沒測過的
7. 明天貼給 Claude 的文字
8. 我的備註：留給你手寫，skill 不會更動

## 需要準備

- Claude Code CLI、Git、Bash（Windows 用 Git Bash）
- GitHub CLI（`gh`）並已登入，用來查 issue 和 PR。不查就把設定留空
- 收集腳本在 Windows（Git Bash）和 Linux（Ubuntu）測過；macOS 請看[已知限制](#已知限制)

## 安裝

在這個 repo 的最外層資料夾執行（Windows 用 Git Bash）：

```bash
mkdir -p ~/.claude/skills ~/.config
cp -r daily-handoff ~/.claude/skills/
cp -n daily-handoff/config.example.sh ~/.config/daily-handoff.conf
```

再打開 `~/.config/daily-handoff.conf`，改成自己的設定：

| 設定 | 用途 |
|---|---|
| `REPOS` | 要查哪些 repo，可用萬用字元 |
| `GH_OWNERS` | 查哪些帳號或組織裡和你有關的 issue／PR |
| `EXTRA_REPOS`、`EXTRA_GH_CONFIG_DIR` | 選用，有第二個 GitHub 帳號時 |
| `OUT_DIR` | 輸出資料夾，用完整路徑。留空的話，第一次使用時會問你，再幫你寫進設定檔 |

設定檔會被當成 Bash 執行，不要放來路不明的內容。

## 使用

```text
/daily-handoff
/daily-handoff 2026-01-31
/daily-handoff 補充：明天上午要先開會
/daily-handoff 這次放到 ~/Documents/交接
```

在指令裡指定的資料夾只有這一次用。要改成固定位置，加一句「以後都放這裡」，或自己改設定檔的 `OUT_DIR`。資料夾不存在時，會先問你要不要建立。

用 `claude -p` 這類沒辦法回答問題的方式執行時，要先設定好 `OUT_DIR`，否則不會寫檔案。

### 每個視窗一份

同時開好幾個視窗時，在每個視窗各執行一次，會各得到一份：

```text
交接-2026-01-31-demo-web-3f9a1c2e.txt
交接-2026-01-31-demo-api-b07d45aa.txt
```

- 中間是視窗名稱，用 `claude -n 名稱` 或 `/rename` 設定。沒取名時會用 Claude Code 自動取的，查不到就寫「未命名」。不能當檔名的字元和空白會換成 `-`。
- 最後 8 碼是對話識別碼，用來分辨同名的視窗。用 `--resume` 續開同一個對話，會更新同一份；`--fork-session` 和 `/clear` 之後是新的對話，會另外寫一份。
- 中途改名時檔名不變，文件開頭的視窗名稱會更新。
- 只寫這個對話的事。其他專案還沒 commit 或還沒推的，只會在回報提一句。
- 這個對話沒有做事時，不會建立檔案。

同一個視窗同一天可以重複執行，前七節會更新成最新狀態：完成的移到「今天完成的」，「明天先做什麼」最多 3 件，要貼給 Claude 的文字只留最新版。

想自己加的內容請寫在最後的「八、我的備註」，這一節由腳本逐字保留。寫在前七節的內容可能會被更新或移動。

每次更新前會備份上一版到 `~/.local/state/daily-handoff/backups/`。每個檔案各留最近一份，超過 30 天的會刪掉。

### 從 0.2.x 更新

以前共用的 `交接-YYYY-MM-DD.txt` 和舊的 `previous.bak` 都不會動，也不會再用到，可以自己決定要不要刪。

## 使用前請注意

- 只會寫入交接文件、上一版的備份和設定檔的 `OUT_DIR`，不會 commit、推送或修改 issue。這是寫給 Claude 的指示，不是技術上的強制限制。
- 文件可能包含專案名稱、issue 內容和未公開的進度。輸出到 repo 裡而且沒有被 git 忽略時，會提醒你，但不會自己改 `.gitignore`。

## 已知限制

- **macOS**：還沒在實機測過，只模擬過 macOS 的指令。遇到問題歡迎開 issue。
- repo 以外的變動（例如主機、後台設定或其他資料夾）收集不到，只能靠這個對話的內容。
- 只知道這個視窗的對話內容。其他視窗要各自執行一次，沒執行的就不會有文件。
- 視窗名稱用 `claude agents --json` 查，Claude Code 改版後可能查不到，這時會寫「未命名」，不影響分辨是哪個對話。
- 以前寫、今天才 rebase 或 amend 的 commit 會標明原本的日期，不算今天完成。查過去的日期時，之後又被 rebase 的 commit 會列在 rebase 那天。
- 不會先 fetch，別人剛推的 commit 可能沒列到。
