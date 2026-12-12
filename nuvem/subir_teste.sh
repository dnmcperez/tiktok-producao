#!/bin/bash
D=gdrive:TikTok_corinthians/teste_nuvem/$(date +%F_%H%M)
cp "$BASE/automacao/dados/logs/teste_nuvem.txt" "$BASE/producao/" 2>/dev/null
rclone copy "$BASE/producao" "$D" --include "*.mp4" --include "*.json" --include "*.txt" --max-age 6h && echo "resultado enviado ao Drive (teste_nuvem)"
