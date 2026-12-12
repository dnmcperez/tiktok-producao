#!/bin/bash
set -e
D=gdrive:TikTok_corinthians
inicio=$(date +%s)
R="--fast-list --checkers 32 --multi-thread-streams 8 --multi-thread-cutoff 32M --drive-acknowledge-abuse --drive-pacer-min-sleep 10ms --drive-pacer-burst 200"
t(){ local a=$(date +%s); "$@"; echo "  $(( $(date +%s)-a )) s: $3"; }
t rclone copy "$D/raiz" "$BASE" --transfers 32 $R
t rclone copy "$D/automacao" "$BASE/automacao" --transfers 64 $R
t rclone copy "$D/scripts" "$BASE/scripts" --transfers 32 $R
t rclone copy "$D/banco" "$BASE/banco" --transfers 16 $R
echo "download: $(( $(date +%s) - inicio )) s"; du -sh "$BASE/automacao" "$BASE/banco"
python3 -m venv "$BASE/venv"
"$BASE/venv/bin/pip" install -q --upgrade pip
"$BASE/venv/bin/pip" install -q -r "$BASE/automacao/requirements.txt" httpx
cp "$BASE/automacao/servidor/package.json" "$BASE/testes/hyperframes/" 2>/dev/null && (cd "$BASE/testes/hyperframes" && npm install --silent) || echo "hyperframes: sem package.json"
