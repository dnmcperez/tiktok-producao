#!/bin/bash
D=gdrive:TikTok_corinthians/teste_nuvem/horario_$(date +%F_%H%M)
rclone copy "$BASE/automacao/dados/logs/nuvem_horario.txt" "$D" 2>/dev/null  # registro completo (antes não subia)
cp "$BASE/automacao/dados/logs/nuvem_horario.txt" "$BASE/automacao/dados/buffer_enviados.json" "$BASE/producao/" 2>/dev/null
[ -d "$BASE/producao/$(date +%F)" ] && rclone copy "$BASE/producao/$(date +%F)" "$D/$(date +%F)" --include "*.mp4" --include "*.json" --include "*.txt"
rclone copy "$BASE/PRONTOS PARA PUBLICAR" "$D/PRONTOS" --include "*.mp4" --include "*.txt" --max-age 6h
# pautas feitas aqui voltam ao PC (puxar_nuvem.ps1) para a trava de assunto repetido
HOJE=$(date +%F)
for p in "$BASE"/producao/$HOJE/*/; do
  [ -f "$p/video_final.mp4" ] || continue
  case "$(basename "$p")" in REVISAR_*|_*) continue;; esac
  printf '{"onde": "nuvem"}' > "$p/feito_fora.json"
  rclone copy "$p" "gdrive:TikTok_corinthians/nuvem_feitos/$HOJE/$(basename "$p")" --include "*.json" --include "*.txt"
done
echo "resultado enviado ao Drive (teste_nuvem)"
