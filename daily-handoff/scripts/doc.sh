#!/usr/bin/env bash
# 讀寫這個對話自己的交接文件：拒絕別的對話的檔案、逐字保留「我的備註」、寫入前備份上一版。
# 用法（前面都可以加 --session '對話識別碼'）：
#   doc.sh open  '交接文件'               列出版本和目前內容
#   doc.sh draft '交接文件' <<'標記'       存成草稿，列出上一版有、草稿沒有的行；不會動到交接文件
#   doc.sh save  '交接文件' 版本 '草稿'    版本相同才寫入
STATE="${DAILY_HANDOFF_STATE:-$HOME/.local/state/daily-handoff}"
NOTES='八、我的備註'
NOTES_LINE='八、我的備註（這裡的內容不會被更動）'

. "$(dirname "${BASH_SOURCE[0]}")/session.sh"
ARG_SID=
if [ "$1" = --session ]; then ARG_SID="$2"; shift; [ $# -gt 0 ] && shift; fi
session_id "$ARG_SID" || exit 1
DOC="$2"
[ -n "$DOC" ] || { echo "用法：doc.sh open|draft|save '交接文件' …"; exit 1; }
command -v cygpath >/dev/null && DOC="$(cygpath -u "$DOC")"
# 只給檔名的話會寫到目前的資料夾，使用者會找不到
case "$DOC" in /*) ;; *) echo "請用 collect.sh「輸出檔案」那一行的完整路徑，不能只給檔名：$DOC"; exit 1 ;; esac
[ -d "$(dirname "$DOC")" ] || { echo "資料夾不存在：$(dirname "$DOC")"; exit 1; }

# 只碰這個對話的檔案：檔名和檔案裡的識別碼都要對
case "$(basename "$DOC")" in
  交接-*-"$SID8.txt"|交接-*-"$SID.txt") ;;
  *) echo "這不是這個對話的交接文件，不讀也不寫：$DOC"; exit 1 ;;
esac
OWNER="$(file_sid "$DOC")"
[ -z "$OWNER" ] || [ "$OWNER" = "$SID" ] || { echo "這份是別的對話寫的，不讀也不寫：$DOC"; exit 1; }

version() { if [ -e "$DOC" ]; then git -C / hash-object --stdin <"$DOC"; else echo new; fi; }  # -C：不受目前資料夾的 repo 影響
# 備註節從第幾行開始，沒有就是空的
notes_at() { [ -e "$1" ] && LC_ALL=C grep -n "^$NOTES" <"$1" | head -1 | cut -d: -f1; }
# 前七節
body() { local n; n="$(notes_at "$1")"; if [ -n "$n" ]; then sed "$n,\$d" "$1"; else cat "$1"; fi; }

case "$1" in
open)
  echo "版本：$(version)"
  if [ ! -e "$DOC" ]; then echo "新檔案"
  elif [ -n "$(notes_at "$DOC")" ]; then echo "有「我的備註」"
  else echo "沒有「我的備註」，寫入時會補上"; fi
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
    body "$D" >"$D.new"
    body "$DOC" >"$D.old"
    echo "----- 上一版有、草稿沒有的行 -----"
    LC_ALL=C awk '{ sub(/^\357\273\277/, ""); gsub(/^[ \t]+|[ \t\r]+$/, "") }
      NR==FNR { seen[$0]; next } /^(視窗|對話識別碼)：/ { next } $0 != "" && !($0 in seen) { print "  " $0; n++ }
      END { if (!n) print "  無" }' "$D.new" "$D.old"
    rm -f "$D.new" "$D.old"
  fi
  exit 0 ;;

save)
  D="$4"
  [ -n "$3" ] && [ -s "$D" ] || { echo "沒有寫入：缺少版本或草稿"; exit 1; }
  # 每個檔案各有一份備份；不同資料夾的同名檔案用路徑的 cksum 分開
  BAK="$STATE/backups/$(basename "$DOC" .txt)-$(printf '%s' "$DOC" | cksum | cut -d' ' -f1).bak"
  O="$(mktemp)" || exit 1
  trap 'rm -f "$O"' EXIT
  NAME="$(session_name)"
  [ -n "$NAME" ] || NAME="$(sed -n '1,6s/^視窗：//p' "$DOC" 2>/dev/null | head -1 | tr -d '\r')"
  # 第一行後面固定寫是哪個視窗，用來辨識，也能用 claude --resume 接續
  { body "$D" | NAME="${NAME:-未命名}" SID="$SID" LC_ALL=C awk '
      !n && $0 == "" { next }
      !top && /^一、/ { top = 1 }
      !top && /^(視窗|對話識別碼)：/ { next }
      { print } !n++ { print "視窗：" ENVIRON["NAME"]; print "對話識別碼：" ENVIRON["SID"] }' |
    LC_ALL=C awk '{ if ($0 == "") { b = b "\n" } else { printf "%s%s\n", b, $0; b = "" } }'; echo; } >"$O"  # 去掉結尾空行
  n="$(notes_at "$DOC")"
  if [ -n "$n" ]; then tail -n +"$n" "$DOC" >>"$O"        # 已有備註節：原封不動，不看草稿寫了什麼
  else printf '%s\n\n' "$NOTES_LINE" >>"$O"; fi
  [ "$(version)" = "$3" ] || { echo "沒有寫入：檔案在期間被改過（可能是使用者手動編輯），請重新 open，用最新內容合併"; exit 3; }
  if [ -e "$DOC" ]; then
    cmp -s "$O" "$DOC" && { rm -f "$D"; echo "內容相同，沒有寫入"; exit 0; }
    mkdir -p "$STATE/backups" && echo '*' >"$STATE/.gitignore" && cp "$DOC" "$BAK" && cmp -s "$DOC" "$BAK" ||
      { echo "沒有寫入：無法備份到 $BAK"; exit 1; }
    find "$STATE/backups" -name '交接-*.bak' -mtime +30 -exec rm -f {} + 2>/dev/null  # 只留 30 天
  fi
  cat "$O" >"$DOC" && cmp -s "$O" "$DOC" || { echo "寫入失敗，上一版在 $BAK"; exit 1; }
  rm -f "$D"
  echo "已寫入 $DOC（$(($(wc -l <"$DOC"))) 行）"
  [ "$3" = new ] || echo "上一版備份：$BAK"
  ;;
*) echo "用法：doc.sh open|draft|save '交接文件' …"; exit 1 ;;
esac
