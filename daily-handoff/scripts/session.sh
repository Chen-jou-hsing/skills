# 給 collect.sh 和 doc.sh 載入：辨識這個對話，決定它的交接文件是哪一份。
# 識別碼由 SKILL.md 的 ${CLAUDE_SESSION_ID} 傳進來；同一個對話續開後不變，分岔（fork）或 /clear 後會是新的。

# session_id '傳進來的值'：設定 SID、SID8，無法確定就說明原因並回傳 1
session_id() {
  local env="$CLAUDE_CODE_SESSION_ID"
  case "$1" in ''|*[!0-9A-Za-z-]*) SID="$env" ;; *) SID="$1" ;; esac
  case "$SID" in *[!0-9A-Za-z-]*) SID= ;; esac
  [ ${#SID} -ge 16 ] || { echo "無法辨識這是哪個對話，不能決定要寫哪一份。請更新 Claude Code 後再試"; return 1; }
  [ -z "$env" ] || [ "$env" = "$SID" ] || { echo "對話識別碼不一致：傳入 $SID，目前是 $env。請重新輸入 /daily-handoff"; return 1; }
  SID8="${SID:0:8}"
}

# 視窗名稱，查不到就沒有輸出
session_name() {
  claude agents --json 2>/dev/null </dev/null | LC_ALL=C awk -v id="$SID" '
    /^ *"sessionId": / { s = $0; sub(/^ *"sessionId": "/, "", s); sub(/",?\r?$/, "", s) }
    /^ *"name": / { n = $0; sub(/^ *"name": "/, "", n); sub(/",?\r?$/, "", n); gsub(/\\"/, "\"", n); gsub(/\\\\/, "\\", n) }
    /^  }/ { if (s == id && n != "" && n != substr(id, 1, 8)) { print n; exit } s = n = "" }'
}

# 名稱轉成可以當檔名的字：不能用的字元和空白換成 -，最多約 30 個中文字
safe_name() {
  local n
  n="$(printf '%s' "$1" | LC_ALL=C tr '\000-\037\177 \\/:*?"<>|`$'"'" '-' | head -c 90 | iconv -c -f UTF-8 -t UTF-8 2>/dev/null)"
  n="$(printf '%s' "$n" | sed -e 's/---*/-/g' -e 's/^[-.]*//' -e 's/[-.]*$//')"
  echo "${n:-未命名}"
}

# 檔案開頭寫的識別碼，沒有就是空的
file_sid() { sed -n '1,6s/^對話識別碼：\([0-9A-Za-z-]*\).*/\1/p' "$1" 2>/dev/null | head -1; }

# own_file 資料夾 日期：這個對話的檔案。已經有就用原檔名（改過視窗名稱也一樣），沒有就用目前的名稱
own_file() {
  local f o
  for f in "$1/交接-$2-"*"-$SID8.txt" "$1/交接-$2-"*"-$SID.txt"; do
    [ -f "$f" ] || continue
    o="$(file_sid "$f")"; [ -z "$o" ] || [ "$o" = "$SID" ] || continue
    echo "$f"; return
  done
  f="$1/交接-$2-$(safe_name "$(session_name)")"
  if [ -e "$f-$SID8.txt" ]; then echo "$f-$SID.txt"; else echo "$f-$SID8.txt"; fi
}
