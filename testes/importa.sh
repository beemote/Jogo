cd "$(dirname "$0")/.."; timeout 280 /home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64 --headless --path . --import 2>&1 | grep -E "ERROR|WARN" | sort | uniq -c | sort -rn | head -${1:-12}
