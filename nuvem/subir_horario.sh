#!/bin/bash
D=gdrive:TikTok_corinthians/teste_nuvem/horario_$(date +%F_%H%M)
cp "$BASE/automacao/dados/logs/nuvem_horario.txt" "$BASE/automacao/dados/buffer_enviados.json" "$BASE/producao/" 2>/dev/null
rclone copy "$BASE/producao" "$D" --include "*.mp4" --include "*.json" --include "*.txt" --max-age 6h
rclone copy "$BASE/PRONTOS PARA PUBLICAR" "$D/PRONTOS" --include "*.mp4" --include "*.txt" --max-age 6h
echo "resultado enviado ao Drive (teste_nuvem)"
