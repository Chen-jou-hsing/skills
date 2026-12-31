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

## 需要準備

- Claude Code CLI、Git、Bash（Windows 用 Git Bash）
- GitHub CLI（`gh`）並已登入，用來查 issue 和 PR。不查就把設定留空
- GNU 版的 `date`。macOS 內建的 `date` 不支援腳本用到的參數，目前不能直接使用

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
| `OUT_DIR` | 選用，輸出資料夾，預設是桌面。資料夾要先建好 |

設定檔會被當成 Bash 執行，不要放來路不明的內容。

## 使用

```text
/daily-handoff
/daily-handoff 2026-01-31
/daily-handoff 補充：明天上午要先開會
```

同一天可以重複執行，新內容會併進同一份文件，不會刪掉原有內容。

## 使用前請注意

- 只會寫入交接文件，不會 commit、推送或修改 issue。這是寫給 Claude 的指示，不是技術上的強制限制。
- 看不到其他對話視窗的內容，只能從 commit 和 issue 推斷。在別的視窗做的決定，可以用補充說明告訴它。
- 不會先 fetch，別人剛推的 commit 可能沒列到。
- 文件可能包含專案名稱、issue 內容和未公開的進度。輸出到 repo 裡的話，記得讓 git 忽略。
