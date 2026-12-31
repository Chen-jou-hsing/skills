#!/usr/bin/env bash
# 把輸出資料夾寫進設定檔的 OUT_DIR，其他設定和註解不動。只在使用者決定要長期使用時執行。
# 用法：set-out-dir.sh '完整路徑'
CONF="${DAILY_HANDOFF_CONF:-$HOME/.config/daily-handoff.conf}"
[ -f "$CONF" ] || { echo "找不到設定檔 ${CONF}，請先參考 config.example.sh 建立"; exit 1; }
NL=$'\n'
case "$1" in
  *"$NL"*) echo "路徑不能換行"; exit 1 ;;
  /*|'~'|'~/'*|'~\'*|[A-Za-z]:[\\/]*|\\\\*) ;;
  *) echo "請用完整路徑：$1"; exit 1 ;;
esac

# 設定檔會被當成 Bash 執行，所以用單引號包住；路徑裡的單引號寫成 '\''
Q="'" E="'\\''" rest="$1" v=
while [ "${rest#*$Q}" != "$rest" ]; do v="$v${rest%%$Q*}$E"; rest="${rest#*$Q}"; done
LINE="OUT_DIR='$v$rest'"

# 群組 1 是縮排，最後一組是行尾註解；中間是一個值（可加引號）
RE="^([[:space:]]*)OUT_DIR=('[^']*'|\"([^\"\\\\]|\\\\.)*\"|\\\\.|[^[:space:]'\"\\\\;&|()<>])*([[:space:]]+#.*|[[:space:]]*)\$"
T="$(mktemp)" || exit 1
trap 'rm -f "$T"' EXIT
while IFS= read -r l || [ -n "$l" ]; do
  if [[ $l =~ $RE ]]; then
    printf '%s%s%s\n' "${BASH_REMATCH[1]}" "$LINE" "${BASH_REMATCH[4]}"
  else printf '%s\n' "$l"; fi
done <"$CONF" >"$T"
grep -q "^[[:space:]]*OUT_DIR='" "$T" || printf '%s\n' "$LINE" >>"$T"

# 實際讀一次，確認結果正確才寫回去
got="$(OUT_DIR=; . "$T" >/dev/null 2>&1; printf '%s' "$OUT_DIR")"
[ "$got" = "$1" ] || { echo "沒有修改設定檔：無法安全改寫 OUT_DIR 那一行，請手動改成 $LINE"; exit 1; }
cat "$T" >"$CONF" && echo "已設定 $LINE"
