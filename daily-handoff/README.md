# daily-handoff

給 Claude Code CLI 使用的自訂 skill。下班前輸入一個指令，它會整理今天的 commit、issue 和這個對話的內容，寫成一份純文字交接文件，讓明天的你或接手的人看完就能繼續。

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

同一天可以重複執行，前七節會更新成最新狀態：完成的移到「今天完成的」，「明天先做什麼」最多 3 件，要貼給 Claude 的文字只留最新版。其他對話寫的未完成事項會保留。

想自己加的內容請寫在最後的「八、我的備註」，這一節由腳本逐字保留。寫在前七節的內容可能會被更新或移動。

每次更新前會備份上一版到 `~/.local/state/daily-handoff/previous.bak`，只留最近一份，下一次更新就會被蓋掉。

## 使用前請注意

- 只會寫入交接文件、上一版的備份和設定檔的 `OUT_DIR`，不會 commit、推送或修改 issue。這是寫給 Claude 的指示，不是技術上的強制限制。
- 文件可能包含專案名稱、issue 內容和未公開的進度。輸出到 repo 裡而且沒有被 git 忽略時，會提醒你，但不會自己改 `.gitignore`。

## 已知限制

- **macOS**：還沒在實機測過，只模擬過 macOS 的指令。遇到問題歡迎開 issue。
- repo 以外的變動（例如主機、後台設定或其他資料夾）收集不到，只能靠這個對話的內容。
- 看不到其他對話視窗的內容，只能從 commit 和 issue 推斷。在別的視窗做的決定，可以用補充說明告訴它。
- 以前寫、今天才 rebase 或 amend 的 commit 會標明原本的日期，不算今天完成。查過去的日期時，之後又被 rebase 的 commit 會列在 rebase 那天。
- 不會先 fetch，別人剛推的 commit 可能沒列到。
