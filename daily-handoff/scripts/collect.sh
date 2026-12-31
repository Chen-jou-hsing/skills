#!/usr/bin/env bash
# 收集某一天的工作紀錄。只讀取，不 fetch、不修改任何 repo。
# 用法：collect.sh [YYYY-MM-DD]，預設今天
export GIT_OPTIONAL_LOCKS=0 GH_PROMPT_DISABLED=1 GIT_TERMINAL_PROMPT=0
DAY="${1:-$(date +%F)}"
NEXT="$(date -d "$DAY +1 day" +%F)" || { echo "日期格式錯誤：$DAY"; exit 1; }
TZO="$(date -d "$DAY" +%:z)"
RANGE="$DAY"T00:00:00"$TZO".."$DAY"T23:59:59"$TZO"

CONF="${DAILY_HANDOFF_CONF:-$HOME/.config/daily-handoff.conf}"
[ -f "$CONF" ] || { echo "找不到設定檔 $CONF，請參考 config.example.sh 建立"; exit 1; }
REPOS=(); GH_OWNERS=(); EXTRA_REPOS=(); EXTRA_GH_CONFIG_DIR=; OUT_DIR=
. "$CONF"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT

repo() {
  local d="$1" n out dirty unp log
  n="$(basename "$d")"
  # worktree 和主 repo 共用 commit，只看它自己的未提交修改
  if [ -d "$d/.git" ]; then
    log="$(git -C "$d" log --all --no-merges --since="$DAY 00:00" --until="$NEXT 00:00" --date=format:%H:%M --format='  %h %ad %an | %s')"
    unp="$(git -C "$d" log --branches --not --remotes --date=short --format='  %h %ad%d %s')"
  fi
  dirty="$(git -C "$d" -c core.quotePath=false status --porcelain 2>&1)"
  [ -z "$log$unp$dirty" ] && return
  echo "## $n（$(git -C "$d" branch --show-current)）"
  [ -n "$log" ] && printf '當天 commit：\n%s\n' "$log"
  [ -n "$unp" ] && printf '還沒推的 commit：\n%s\n' "$(head -20 <<<"$unp")"
  if [ -n "$dirty" ]; then
    echo "還沒 commit 的檔案（最後修改日）："
    head -20 <<<"$dirty" | while IFS= read -r l; do
      f="${l:3}"; f="${f##* -> }"; f="${f#\"}"; f="${f%\"}"
      echo "  $l（$(date -r "$d/$f" +%F 2>/dev/null || echo 已刪除)）"
    done
    [ "$(wc -l <<<"$dirty")" -gt 20 ] && echo "  …共 $(wc -l <<<"$dirty") 個"
  fi
  echo
}

i=0
for d in "${REPOS[@]}"; do
  [ -e "$d/.git" ] || continue
  repo "${d%/}" >"$T/$(printf %03d $i)" 2>&1 &
  i=$((i+1))
done
J='.[]|"  \(.repository.nameWithOwner // "")#\(.number) [\(.state|ascii_downcase)] \(.title)\n    \(.url)"'
winpath() { command -v cygpath >/dev/null && cygpath -w "$1" || echo "$1"; }
for o in "${GH_OWNERS[@]}"; do
  gh search issues --owner "$o" --involves @me --updated "$RANGE" --include-prs --limit 50 \
    --json repository,number,state,title,url -q "$J" >"$T/gh1-$o" 2>&1 || echo "  $o 查詢失敗" >>"$T/gh1-$o" &
done
for r in "${EXTRA_REPOS[@]}"; do
  GH_CONFIG_DIR="$(winpath "$EXTRA_GH_CONFIG_DIR")" gh issue list -R "$r" --state all --search "updated:$RANGE" --limit 50 \
    --json number,state,title,url -q "$J" >"$T/gh2-${r//\//-}" 2>&1 || echo "  $r 查詢失敗" >>"$T/gh2-${r//\//-}" &
done
if [ -n "$OUT_DIR" ]; then winpath "$OUT_DIR" >"$T/desk"
elif command -v powershell.exe >/dev/null; then
  powershell.exe -NoProfile -Command '[Console]::OutputEncoding=[Text.Encoding]::UTF8;[Environment]::GetFolderPath("Desktop")' | tr -d '\r' >"$T/desk" &
else echo "$HOME/Desktop" >"$T/desk"; fi
wait

echo "日期：$DAY"
F="$(cat "$T/desk")/交接-$DAY.txt"
command -v cygpath >/dev/null && { U="$(cygpath -u "$F")"; F="$(cygpath -w "$F")"; } || U="$F"
[ -e "$U" ] && echo "輸出檔案：$F（已存在，要合併）" || echo "輸出檔案：$F（新檔案）"
echo; echo "# 專案（只列有動靜的，共查 $i 個；沒有 fetch，遠端的新內容可能沒列到）"
cat "$T"/[0-9]* 2>/dev/null
echo "# 當天有更新、和你有關的 issue／PR"; cat "$T"/gh1-* 2>/dev/null | grep . || echo "  無"
[ ${#EXTRA_REPOS[@]} -gt 0 ] && { echo "# 當天有更新的 issue（另一個帳號）"; cat "$T"/gh2-* 2>/dev/null | grep . || echo "  無"; }
exit 0
