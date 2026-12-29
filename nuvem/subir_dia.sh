#!/bin/bash
# Resultado ao Drive: vídeos e registro em nuvem_diario/<data>; pautas (json/txt + feito_fora.json) em nuvem_feitos,
# que o PC puxa no começo de cada rodada (puxar_nuvem.ps1) para não repetir assunto.
HOJE=${DIA:-$(date +%F)}
D=gdrive:TikTok_corinthians/nuvem_diario/${HOJE}_$(date +%H%M)
rclone copy "$BASE/automacao/dados/logs/nuvem_dia.txt" "$D"
rclone copy "$BASE/automacao/dados/buffer_enviados.json" "$D"
rclone copy "$BASE/PRONTOS PARA PUBLICAR" "$D/PRONTOS" --include "*.mp4" --include "*.txt" --max-age 12h
# 28/12: rodada de um dia avulso (DIA = dia da postagem) grava as pastas no dia da PRODUÇÃO: sobe as duas pastas,
# senão a trava de assunto das próximas rodadas não vê esses vídeos (28/12: Bidon saiu 2 vezes no mesmo dia)
for d in $(printf '%s\n' "$HOJE" "$(date +%F)" | sort -u); do
  [ -d "$BASE/producao/$d" ] && rclone copy "$BASE/producao/$d" "$D/$d" --include "*.json" --include "*.txt"
  for p in "$BASE"/producao/$d/*/; do
    [ -f "$p/video_final.mp4" ] || continue
    case "$(basename "$p")" in REVISAR_*|_*) continue;; esac
    # 29/12: vídeo reprovado no controle (ex.: narração cortada) não virou vídeo: não pode travar o assunto
    grep -qE '"status": *"(OK|ATENCAO)"' "$p/qualidade.json" 2>/dev/null || continue
    printf '{"onde": "nuvem"}' > "$p/feito_fora.json"
    rclone copy "$p" "gdrive:TikTok_corinthians/nuvem_feitos/$d/$(basename "$p")" --include "*.json" --include "*.txt"
  done
done
echo "resultado enviado ao Drive"
