#!/usr/bin/env bash
# 讀寫交接文件：檢查有沒有被別的對話改過、逐字保留「我的備註」、寫入前備份上一版。
# 用法：
#   doc.sh open  '交接文件'               列出版本和目前內容
#   doc.sh draft '交接文件' <<'標記'       存成草稿，列出上一版有、草稿沒有的行；不會動到交接文件
#   doc.sh save  '交接文件' 版本 '草稿'    版本相同才寫入
STATE="${DAILY_HANDOFF_STATE:-$HOME/.local/state/daily-handoff}"
NOTES='八、我的備註'
NOTES_LINE='八、我的備註（這裡的內容不會被更動）'

DOC="$2"
[ -n "$DOC" ] || { echo "用法：doc.sh open|draft|save '交接文件' …"; exit 1; }
command -v cygpath >/dev/null && DOC="$(cygpath -u "$DOC")"
[ -d "$(dirname "$DOC")" ] || { echo "資料夾不存在：$(dirname "$DOC")"; exit 1; }

version() { if [ -e "$DOC" ]; then git hash-object --stdin <"$DOC"; else echo new; fi; }
# 備註節從第幾行開始，沒有就是空的
notes_at() { [ -e "$1" ] && LC_ALL=C grep -n "^$NOTES" <"$1" | head -1 | cut -d: -f1; }
# 前七節
body() { local n; n="$(notes_at "$1")"; if [ -n "$n" ]; then sed "$n,\$d" "$1"; else cat "$1"; fi; }

case "$1" in
open)
  echo "版本：$(version)"
  if [ ! -e "$DOC" ]; then echo "新檔案"
  elif [ -n "$(notes_at "$DOC")" ]; then echo "有「我的備註」"
  else echo "舊版文件，沒有「我的備註」"; fi
  [ -e "$DOC" ] && { echo "----- 目前內容 -----"; cat "$DOC"; }
  exit 0 ;;

draft)
  D="$(mktemp)" || exit 1
  cat >"$D"
  for h in 一、明天先做什麼 二、今天完成的 三、做到一半的 四、等人決定或等外部的 五、還沒 六、測過和沒測過的 七、明天貼給; do
    c="$(body "$D" | LC_ALL=C grep -c "^$h")"
    [ "$c" -eq 1 ] || { echo "草稿不能用：「${h}」這一節應該剛好一個，實際 $c 個"; rm -f "$D"; exit 1; }
  done
  echo "草稿：$D"
  if [ -e "$DOC" ]; then
    # 舊版文件沒有備註節，移到草稿備註節的行也算保留
    if [ -n "$(notes_at "$DOC")" ]; then body "$D"; else cat "$D"; fi >"$D.new"
    body "$DOC" >"$D.old"
    echo "----- 上一版有、草稿沒有的行 -----"
    LC_ALL=C awk '{ sub(/^\357\273\277/, ""); gsub(/^[ \t]+|[ \t\r]+$/, "") }
      NR==FNR { seen[$0]; next } $0 != "" && !($0 in seen) { print "  " $0; n++ }
      END { if (!n) print "  無" }' "$D.new" "$D.old"
    rm -f "$D.new" "$D.old"
  fi
  exit 0 ;;

save)
  D="$4"
  [ -n "$3" ] && [ -s "$D" ] || { echo "沒有寫入：缺少版本或草稿"; exit 1; }
  O="$(mktemp)" || exit 1
  trap 'rm -f "$O"' EXIT
  { body "$D" | LC_ALL=C awk '{ if ($0 == "") { b = b "\n" } else { printf "%s%s\n", b, $0; b = "" } }'; echo; } >"$O"  # 去掉結尾空行
  n="$(notes_at "$DOC")"; m="$(notes_at "$D")"
  if [ -n "$n" ]; then tail -n +"$n" "$DOC" >>"$O"        # 已有備註節：原封不動，不看草稿寫了什麼
  elif [ -e "$DOC" ] && [ -n "$m" ]; then tail -n +"$m" "$D" >>"$O"  # 舊版升級：用草稿移過來的
  else printf '%s\n\n' "$NOTES_LINE" >>"$O"; fi
  [ "$(version)" = "$3" ] || { echo "沒有寫入：檔案已經被改過，請重新 open，用最新內容合併"; exit 3; }
  if [ -e "$DOC" ]; then
    cmp -s "$O" "$DOC" && { rm -f "$D"; echo "內容相同，沒有寫入"; exit 0; }
    mkdir -p "$STATE" && echo '*' >"$STATE/.gitignore" && cp "$DOC" "$STATE/previous.bak" && cmp -s "$DOC" "$STATE/previous.bak" ||
      { echo "沒有寫入：無法備份到 $STATE"; exit 1; }
  fi
  cat "$O" >"$DOC" && cmp -s "$O" "$DOC" || { echo "寫入失敗，上一版在 $STATE/previous.bak"; exit 1; }
  rm -f "$D"
  echo "已寫入 $DOC（$(($(wc -l <"$DOC"))) 行）"
  [ "$3" = new ] || echo "上一版備份：$STATE/previous.bak"
  ;;
*) echo "用法：doc.sh open|draft|save '交接文件' …"; exit 1 ;;
esac
