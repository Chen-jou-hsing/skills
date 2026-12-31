# 啟動、查看與關閉 CLI

以 Claude Code 2.1.358 確認。版本不同時，先看 `claude --help` 還有沒有這些選項。

## 開視窗

共同的部分：

```
claude -n <名稱> --model <模型> --permission-mode <模式> "Read <交辦檔路徑> and do the task it describes."
```

- 分工表沒有指定模型就拿掉 `--model <模型>`，會用 Claude Code 原本的預設。下面各平台的指令也一樣
- `--model` 可以填別名（例如 `haiku`、`sonnet`、`opus`）或完整名稱，只影響那個視窗
- 需要瀏覽器才加 `--chrome`
- 名稱用分工表上的，取名規則在 `SKILL.md` 第 2 步
- 權限模式用和主控相同的，或使用者指定的。主控的模式看自己收到的系統說明；看不出來，就請使用者看主控視窗最下面那一行（例如 `auto mode on`）
- 模式不同時，訊息可能會先被保留，等使用者在那個視窗同意。用 `auto` 啟動的 CLI，傳來的訊息仍可能標示 `prompting`（原因沒查到），以那個視窗實際有沒有跳出詢問為準
- 不要用 `bypassPermissions`，除非使用者明確要求
- 指令只放這一句英文，內容都寫在交辦檔，可以避開引號、換行和中文編碼的問題

**Windows（PowerShell，已實測）**：會開新的主控台視窗，並印出 PID

```powershell
$p = Start-Process claude -WorkingDirectory '<資料夾>' -PassThru -ArgumentList '-n <名稱> --model <模型> --permission-mode <模式> "Read <交辦檔路徑> and do the task it describes."'
$p.Id
```

**macOS（沒有實測）**

```bash
osascript -e 'tell application "Terminal" to do script "cd <資料夾> && claude -n <名稱> --model <模型> --permission-mode <模式> \"Read <交辦檔路徑> and do the task it describes.\""'
```

**Linux（沒有實測，依桌面環境而定）**

```bash
gnome-terminal --working-directory='<資料夾>' -- claude -n <名稱> --model <模型> --permission-mode <模式> "Read <交辦檔路徑> and do the task it describes."
```

沒有桌面環境但在 tmux 裡，改用 `tmux new-window -n <名稱> -c '<資料夾>' '<claude 指令>'`（沒有實測）。

都開不起來時，把指令給使用者，請使用者自己開終端機貼上。

## 核對模型

`--model` 打錯或不能用時，視窗還是會開，不會先擋下來。從 `claude agents --json` 拿到那個 CLI 的 `sessionId`，再用 bash 看對話紀錄：

```bash
grep -h '"type":"assistant"' ~/.claude/projects/*/<sessionId>.jsonl | sed 's/"content":\[.*//' | grep -oE '"model":"[^"]+"' | sort | uniq -c
```

- 只有一種，而且是指定的那一類：正常。沒指定的，和使用者的預設比對
- `<synthetic>`：Claude Code 自己產生的訊息，通常是錯誤。請使用者看那個視窗；模型不存在時會寫 `There's an issue with the selected model`。這時補送交辦沒有用
- 沒有輸出：還沒開始回應，等一下再查
- 不要直接在整個檔案搜 `model`，裡面有工具自己的模型設定，會誤判

對話紀錄的格式沒有保證，查不到就請使用者在那個視窗輸入 `/status` 看。

## 信任資料夾

沒信任過的資料夾，開視窗時會先問要不要信任，由使用者本人按。不要改設定檔去跳過，也不要改用 `-p` 避開。

## 背景執行（`--bg`）

`claude --bg` 沒有視窗，使用者會找不到它，所以預設不用。使用者要用時：

- 資料夾沒信任過會直接失敗，顯示 `Workspace not trusted`。請使用者先在那個資料夾開一次 `claude` 並按信任，再重試
- 啟動後會印出 id。告訴使用者用 `claude attach <id>` 接上，`claude logs <id>` 看最近的輸出

## 查看狀態

`ListAgents`，或 `claude agents --json`（列出名稱、PID、資料夾、狀態）。`idle` 和 `done` 都不能當成工作完成。

## 關閉

只關你記下來的那幾個：

- 背景的：`claude stop <id>`，對話會保留
- 有視窗的：請使用者在視窗輸入 `/exit`。使用者要你關時，先用 `claude agents --json` 確認那個 PID 的名稱和資料夾仍是你開的那個，再結束該 PID（Windows：`Stop-Process -Id <PID>`；macOS／Linux：`kill <PID>`，沒有實測）。不要用程序名稱關，會關到使用者的其他 CLI

## 沒有 SendMessage

沒有這個工具時（寫回報檔、等檔案出現在 Windows 測過；沒有在真的缺少這個工具的環境測過）：

- 交辦檔的「收到後」「完成或卡住時」改成寫進指定的回報檔，放在交辦檔旁邊，一個 CLI 一個檔案
- 用背景指令等回報檔出現，再讀它。狀態用 `claude agents --json` 看
- 補充交辦時，給使用者可以直接貼到那個視窗的文字
- 使用者要在視窗之間貼來貼去，兩個以上會很麻煩。能用子代理完成的，建議改用子代理
