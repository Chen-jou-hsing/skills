# 複製到 ~/.config/daily-handoff.conf 再改成自己的。這個檔案會被當成 bash 執行
REPOS=(~/projects/*/)                 # 要查的 repo，可用萬用字元
GH_OWNERS=(your-org)                  # 查這些帳號或組織裡和你有關的 issue／PR，不用就留空 ()

# 選用：有第二個 GitHub 帳號時
# EXTRA_REPOS=(your-name/your-repo)
# EXTRA_GH_CONFIG_DIR="$HOME/.config/gh-personal"

# 選用：輸出資料夾，預設是桌面
# OUT_DIR="$HOME/Desktop"
