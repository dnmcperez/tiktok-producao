#!/bin/bash
# Resultado ao Drive: vídeos e registro em nuvem_diario/<data>; pautas (json/txt + feito_fora.json) em nuvem_feitos,
# que o PC puxa no começo de cada rodada (puxar_nuvem.ps1) para não repetir assunto.
HOJE=${DIA:-$(date +%F)}
D=gdrive:TikTok_corinthians/nuvem_diario/${HOJE}_$(date +%H%M)
rclone copy "$BASE/automacao/dados/logs/nuvem_dia.txt" "$D"
rclone copy "$BASE/automacao/dados/buffer_enviados.json" "$D"
rclone copy "$BASE/PRONTOS PARA PUBLICAR" "$D/PRONTOS" --include "*.mp4" --include "*.txt" --max-age 12h
[ -d "$BASE/producao/$HOJE" ] && rclone copy "$BASE/producao/$HOJE" "$D/$HOJE" --include "*.json" --include "*.txt"
for p in "$BASE"/producao/$HOJE/*/; do
  [ -f "$p/video_final.mp4" ] || continue
  case "$(basename "$p")" in REVISAR_*|_*) continue;; esac
  printf '{"onde": "nuvem"}' > "$p/feito_fora.json"
  rclone copy "$p" "gdrive:TikTok_corinthians/nuvem_feitos/$HOJE/$(basename "$p")" --include "*.json" --include "*.txt"
done
echo "resultado enviado ao Drive"
