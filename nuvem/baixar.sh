#!/bin/bash
set -e
D=gdrive:TikTok_corinthians
inicio=$(date +%s)
rclone copy "$D/automacao" "$BASE/automacao" --transfers 16 --checkers 16 --fast-list
rclone copy "$D/banco" "$BASE/banco" --transfers 8 --fast-list
echo "download: $(( $(date +%s) - inicio )) s"; du -sh "$BASE/automacao" "$BASE/banco"
python3 -m venv "$BASE/venv"
"$BASE/venv/bin/pip" install -q --upgrade pip
"$BASE/venv/bin/pip" install -q -r "$BASE/automacao/requirements.txt" httpx
cp "$BASE/automacao/servidor/package.json" "$BASE/testes/hyperframes/" 2>/dev/null && (cd "$BASE/testes/hyperframes" && npm install --silent) || echo "hyperframes: sem package.json"
