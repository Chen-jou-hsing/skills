#!/usr/bin/env bash
# 收集某一天的工作紀錄。只讀取，不 fetch、不修改任何 repo。
# 用法：collect.sh [--session '對話識別碼'] [--out '資料夾'] [YYYY-MM-DD]，日期預設今天；--out 只有這一次用，不改設定
unset MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL  # Git Bash 有設這些時，git 會讀不到 /c/... 的路徑
export GIT_OPTIONAL_LOCKS=0 GH_PROMPT_DISABLED=1 GIT_TERMINAL_PROMPT=0
. "$(dirname "${BASH_SOURCE[0]}")/session.sh"
OUT= ARG_SID=
while :; do
  case "$1" in
    --out) OUT="$2"; [ -n "$OUT" ] || { echo "--out 後面要有資料夾路徑"; exit 1; } ;;
    --session) ARG_SID="$2" ;;
    *) break ;;
  esac
  shift; [ $# -gt 0 ] && shift
done
session_id "$ARG_SID" || exit 1
DAY="${1:-$(date +%F)}"
bad() { echo "日期格式錯誤：$DAY"; exit 1; }
if date --version >/dev/null 2>&1; then  # GNU
  NEXT="$(date -d "$DAY +1 day" +%F)" || bad
  TZO="$(date -d "$DAY" +%:z)"
  mday() { date -r "$1" +%F; }
else  # macOS 內建（BSD）。不存在的日期會被自動進位，所以轉回來比對
  [ "$(date -j -f '%Y-%m-%d %H:%M:%S' "$DAY 12:00:00" +%F 2>/dev/null)" = "$DAY" ] || bad
  NEXT="$(date -j -v+1d -f '%Y-%m-%d %H:%M:%S' "$DAY 12:00:00" +%F)" || bad
  TZO="$(date -j -f '%Y-%m-%d %H:%M:%S' "$DAY 00:00:00" +%z)"; TZO="${TZO%??}:${TZO#???}"
  mday() { stat -L -f %Sm -t %F "$1"; }
fi
# 變數後面緊接中文時要寫成 ${x}，否則 macOS 的 Bash 3.2 可能把中文當成變數名稱的一部分
RANGE="$DAY"T00:00:00"$TZO".."$DAY"T23:59:59"$TZO"

CONF="${DAILY_HANDOFF_CONF:-$HOME/.config/daily-handoff.conf}"
[ -f "$CONF" ] || { echo "找不到設定檔 ${CONF}，請參考 config.example.sh 建立"; exit 1; }
REPOS=(); GH_OWNERS=(); EXTRA_REPOS=(); EXTRA_GH_CONFIG_DIR=; OUT_DIR=
. "$CONF"
[ -n "$OUT" ] && OUT_DIR="$OUT"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT

# 篩選用的是 commit 時間；rebase、amend 會更新它，但作者時間不變。作者日期不是當天的要標明
mark() {
  local h a c an s
  while IFS=$'\t' read -r h a c an s; do
    if [ "${a% *}" = "$DAY" ]; then echo "  $h ${a#* } $an | $s"
    else echo "  $h ${c#* } $an | ${s}（${a% *} 寫的，當天重新提交）"; fi
  done
}

repo() {
  local d="$1" n dirty unp log head pushed= bare stash=
  n="$(basename "$d")"
  # worktree 和主 repo 共用 commit，只看它自己的未提交修改
  if [ -d "$d/.git" ]; then
    log="$(git -C "$d" log --exclude=refs/stash --all --no-merges --since="$DAY 00:00" --until="$NEXT 00:00" --date=format-local:'%F %H:%M' --format='%h%x09%ad%x09%cd%x09%an%x09%s' | mark)"
    head="$(git -C "$d" rev-parse -q --verify HEAD)"  # 沒有在分支上的 commit 也要算
    unp="$(git -C "$d" log ${head:+HEAD} --branches --not --remotes --date=short-local --format='  %h %ad%d %s')" && pushed=1
    stash="$(git -C "$d" stash list --date=format-local:%F --format=%cd | awk -v day="$DAY" '
      function add() { out = out s (last == day ? "當天" : last " ") "建立 " c " 個"; s = "、"; c = 0 }
      NR > 1 && $0 != last { add() }
      { last = $0; c++ }
      END { if (NR) { add(); print "有 " NR " 個 stash（" out "）" } }')"
  fi
  dirty="$(git -C "$d" -c core.quotePath=false status --porcelain 2>&1)"
  [ -z "$log$unp$dirty" ] && [ -z "$stash" ] && return
  echo "## ${n}（$(git -C "$d" branch --show-current)）"
  [ -n "$log" ] && printf '當天 commit：\n%s\n' "$log"
  if [ -n "$unp" ] && [ -z "$(git -C "$d" remote)" ]; then echo "沒有遠端，commit 只在這台電腦"
  elif [ -n "$unp" ]; then
    printf '還沒推的 commit：\n%s\n' "$(head -20 <<<"$unp")"
    [ "$(wc -l <<<"$unp")" -gt 20 ] && echo "  …共 $(($(wc -l <<<"$unp"))) 個，只列最新 20 個"
  elif [ -n "$pushed" ] && [ -n "$(git -C "$d" remote)" ]; then
    bare="$(git -C "$d" for-each-ref --format='%(refname:short) %(upstream)' refs/heads | awk 'NF == 1 { out = out s $1; s = "、" } END { print out }')"
    echo "沒有還沒推的 commit${bare:+（沒有上游的分支：${bare}，但 commit 都已在遠端）}"
  fi
  [ -n "$stash" ] && echo "$stash"
  if [ -n "$dirty" ]; then
    echo "還沒 commit 的檔案（最後修改日）："
    head -20 <<<"$dirty" | while IFS= read -r l; do
      f="${l:3}"; f="${f##* -> }"; f="${f#\"}"; f="${f%\"}"
      echo "  ${l}（$(mday "$d/$f" 2>/dev/null || echo 已刪除)）"
    done
    [ "$(wc -l <<<"$dirty")" -gt 20 ] && echo "  …共 $(($(wc -l <<<"$dirty"))) 個"
  fi
  echo
}

i=0
for d in "${REPOS[@]}"; do
  [ -e "$d/.git" ] || continue
  repo "${d%/}" >"$T/$(printf %03d $i)" 2>&1 &
  i=$((i+1))
done
# 多查一筆，用來判斷有沒有超過 50 筆
J='(.[:50][]|"  \(.repository.nameWithOwner // "")#\(.number) [\(.state|ascii_downcase)] \(.title)\n    \(.url)"),(if length>50 then "  …超過 50 筆，只列前 50 筆" else empty end)'
winpath() { command -v cygpath >/dev/null && cygpath -w "$1" || echo "$1"; }
for o in "${GH_OWNERS[@]}"; do
  gh search issues --owner "$o" --involves @me --updated "$RANGE" --include-prs --limit 51 \
    --json repository,number,state,title,url -q "$J" >"$T/gh1-$o" 2>&1 || echo "  $o 查詢失敗" >>"$T/gh1-$o" &
done
for r in "${EXTRA_REPOS[@]}"; do
  GH_CONFIG_DIR="$(winpath "$EXTRA_GH_CONFIG_DIR")" gh issue list -R "$r" --state all --search "updated:$RANGE" --limit 51 \
    --json number,state,title,url -q "$J" >"$T/gh2-${r//\//-}" 2>&1 || echo "  $r 查詢失敗" >>"$T/gh2-${r//\//-}" &
done
# 沒設定輸出資料夾時不自行決定，只查桌面位置給使用者當選項
if [ -z "$OUT_DIR" ]; then
  if command -v powershell.exe >/dev/null; then
    powershell.exe -NoProfile -Command '[Console]::OutputEncoding=[Text.Encoding]::UTF8;[Environment]::GetFolderPath("Desktop")' 2>/dev/null | tr -d '\r' >"$T/desk" &
  elif [ -d "$HOME/Desktop" ]; then echo "$HOME/Desktop" >"$T/desk"; fi
fi
wait

echo "日期：$DAY"
outfile() {
  local p="$OUT_DIR" u f a
  case "$p" in '~') p="$HOME" ;; '~/'*|'~\'*) p="$HOME/${p#??}" ;; esac
  if command -v cygpath >/dev/null; then p="$(cygpath -u "$p")"
  else case "$p" in [A-Za-z]:[\\/]*) command -v wslpath >/dev/null && p="$(wslpath -u "$p")" ;; esac; fi
  case "$p" in /*) ;; *) echo "輸出檔案：無法使用「${OUT_DIR}」，請改用這台電腦的完整路徑"; return ;; esac
  u="$(own_file "${p%/}" "$DAY")"; f="$(winpath "$u")"
  if [ ! -d "$p" ]; then echo "輸出檔案：${f}（資料夾不存在，要先問使用者是否建立）"
  elif [ -e "$u" ]; then echo "輸出檔案：${f}（這個對話寫過，要更新）"
  else echo "輸出檔案：${f}（這個對話還沒寫過）"; fi
  # 資料夾可能還沒建立，往上找到存在的那一層再查
  a="$p"; while [ ! -d "$a" ]; do a="$(dirname "$a")"; done
  if [ "$(git -C "$a" rev-parse --is-inside-work-tree 2>/dev/null)" = true ]; then
    git -C "$a" check-ignore -q "$u" 2>/dev/null
    [ $? -eq 1 ] && echo "注意：這個位置在 git repo 裡而且沒有被忽略，文件可能被 commit"
  fi
}
if [ -n "$OUT_DIR" ]; then outfile
else
  echo "輸出檔案：尚未設定輸出資料夾，要先問使用者"
  [ -s "$T/desk" ] && echo "桌面位置（可當選項）：$(cat "$T/desk")"
fi
echo; echo "# 專案（只列有動靜的，共查 $i 個；沒有 fetch，遠端的新內容可能沒列到）"
cat "$T"/[0-9]* 2>/dev/null
echo "# 當天有更新、和你有關的 issue／PR"; cat "$T"/gh1-* 2>/dev/null | grep . || echo "  無"
[ ${#EXTRA_REPOS[@]} -gt 0 ] && { echo "# 當天有更新的 issue（另一個帳號）"; cat "$T"/gh2-* 2>/dev/null | grep . || echo "  無"; }
exit 0
