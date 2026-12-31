# Skills

給 AI coding agent 使用的自訂 skill，目前以 Claude Code CLI 為主。每個資料夾是一個獨立的 skill，可以只安裝需要的。

## Skill 列表

| Skill | 用途 | 啟動方式 | 適用工具 | 版本 |
|---|---|---|---|---|
| [`ship-develop`](ship-develop/) | 給它一個 issue 或需求，從拉最新程式、修改、測試一路做到推上開發分支，再檢查測試區並回報 | 手動輸入 `/ship-develop` | Claude Code CLI | 0.5.2 |
| [`daily-handoff`](daily-handoff/) | 下班前整理今天的 commit、issue 和對話內容，寫成一份交接文件 | 手動輸入 `/daily-handoff` | Claude Code CLI | 0.2.3 |
| [`cli-lead`](cli-lead/) | 讓一個對話當主控，讀交接文件後把工作分給多個各自開視窗的 CLI，並負責交辦、收回報、核對和整理要決定的事 | 手動輸入 `/cli-lead` | Claude Code CLI | 0.1.0 |

## 安裝

下載這個 repo，在最外層資料夾執行以下指令，把需要的 skill 複製到 Claude Code 的個人 skill 目錄。以 `ship-develop` 為例：

**macOS／Linux**

```bash
mkdir -p ~/.claude/skills
cp -r ship-develop ~/.claude/skills/
```

**Windows（PowerShell）**

```powershell
New-Item -ItemType Directory -Force "$HOME\.claude\skills" | Out-Null
Copy-Item -Recurse ship-develop "$HOME\.claude\skills\"
```

如果已經有同名的 skill，請先備份，避免覆蓋。複製完後開新對話就能使用。

## 使用前請注意

- 安裝前先讀過 `SKILL.md`，確認它會做什麼。有些 skill 會修改程式、commit 或推送。
- 部分 skill 可以另外放自己的設定檔，請看各 skill 的 `README.md`。
- skill 裡的限制是寫給 Claude 的指示，不是技術上的強制限制。重要分支請另外設定 branch protection。

## 授權

[MIT](LICENSE)

## 聯絡

jouhsing：<seed006619@gmail.com>
