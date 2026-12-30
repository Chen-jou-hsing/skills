# ship-develop

給 Claude Code CLI 使用的自訂 skill。你給它一個 issue 或需求，它會從拉最新程式一路做到推上開發分支，再打開 Chrome 檢查測試區，最後回報結果。

## 安裝

把 `SKILL.md` 放到：

```
~/.claude/skills/ship-develop/SKILL.md
```

Windows 是 `%USERPROFILE%\.claude\skills\ship-develop\SKILL.md`。放好後開新對話。

**使用前請先改 `SKILL.md` 這兩處：**

1. repo 所在路徑，預設是 `~/projects/<repo>`
2. 第 1 步的「專案例外」，改成自己的規則或刪除

## 需求

- Claude Code CLI、git
- 能讀寫 issue 的工具，例如已登入的 GitHub CLI（`gh`）或 GitHub MCP server
- 選用：Claude in Chrome 擴充功能，用來直接檢查測試區與操作平台設定

## 使用

先保持 Chrome 開著，用 `claude --chrome` 啟動，再輸入：

```
/ship-develop <專案名稱> <issue 編號或需求>
```

- `/ship-develop demo-project #1`
- `/ship-develop demo-api 新增健康檢查 API`

它只能手動輸入，Claude 不會自己啟動。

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

1. **拉最新進度**：決定分支（`develop` → `dev` → 都沒有就問），確認要記錄在哪
2. **修改**：找對應的 issue，只改範圍內的事
3. **驗證**：跑測試與 build，沒過就不推送
4. **記錄並推送**：寫紀錄、更新版本號、檢查沒有夾帶金鑰
5. **檢查測試區**：有 Chrome 就直接檢查，沒有就給檢查清單；沒有網頁的給 log／API 確認步驟。需要改平台設定時，先列出要改的內容，你同意後才儲存
6. **回報**：每項「通過／不通過／無法確認」，以及哪些沒驗證

完整規則請看 [`SKILL.md`](SKILL.md)。

## 版本

目前版本：0.2.0。完整流程還沒有從頭到尾實際跑過，建議先用小 issue 試。

- [版本紀錄](CHANGELOG.md)
- [開發日誌](docs/devlog/)

## 授權

[MIT](../LICENSE)

## 聯絡

jouhsing：<seed006619@gmail.com>
