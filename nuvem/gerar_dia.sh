#!/bin/bash
# Produção diária da nuvem (dono, 20/12): faz os vídeos dos horários de config "horarios_nuvem" (hoje 12h e 15h) para HOJE.
# O comum.py, no servidor, deixa só esses horários; o PC faz os outros. O Buffer entra no passo seguinte.
cd "$BASE/automacao"
PY=$BASE/venv/bin/python
export PRODUZIR_PARA=${DIA:-$(date +%F)}
DM=$(date -d "$PRODUZIR_PARA" +%d-%m)
echo "dia de postagem: $PRODUZIR_PARA"
$PY - <<'PY'
import json, os; p='config.json'; c=json.load(open(p,encoding='utf-8')); c.setdefault('buffer',{})['ativo']=False
# 24/12: só os horários que ainda faltam hoje (passo "Conferir"); a rodada reserva nunca refaz horário já agendado
falta = [h for h in (os.environ.get('FALTA') or '').split(',') if h]
if falta: c['horarios_nuvem'] = falta
json.dump(c,open(p,'w',encoding='utf-8'),ensure_ascii=False,indent=2)
print("horarios da nuvem:", ", ".join(c.get("horarios_nuvem") or []) or "NENHUM")
PY
# pautas do PC vêm sem vídeo: reprovadas não são retomadas aqui; as aprovadas entram na trava de assunto repetido
$PY "$GITHUB_WORKSPACE/nuvem/ajustar_auditoria.py" "$BASE"
rm -rf "$BASE"/producao/*/REVISAR_* 2>/dev/null
# 21/12: o pedido "publicar agora" do botão do PC vem no Drive e dava horário errado (09h52) ao vídeo da nuvem
rm -f dados/publicar_agora.json
# vídeos que a própria nuvem já fez (com feito_fora.json) também entram na trava de assunto repetido
rclone copy gdrive:TikTok_corinthians/nuvem_feitos "$BASE/producao" --include "*.json" --include "*.txt" 2>/dev/null
$PY - <<'PY'
import json, os
from pathlib import Path
n = 0
for q in Path(os.environ['BASE'], 'producao').glob('*/*/qualidade.json'):
    p = q.parent
    try: st = json.loads(q.read_text(encoding='utf-8')).get('status')
    except Exception: continue
    if st in ('OK', 'ATENCAO') and not (p / 'video_final.mp4').exists() and not (p / 'feito_fora.json').exists():
        (p / 'feito_fora.json').write_text('{"onde": "pc"}', encoding='utf-8'); n += 1
print(f"videos do PC na trava de assunto: {n}")
PY
# 27/12 (dono: nenhum horário sem vídeo): se nenhuma rodada de cobertura depois desta ainda alcança algum horário que falta,
# é a última chance dele: o pipeline aceita a melhor pauta disponível (ULTIMA_CHANCE=1), sem repetir assunto do dia
export ULTIMA_CHANCE=$($PY - <<'PY'
import os, time
dia, falta = os.environ.get("PRODUZIR_PARA", ""), [h for h in (os.environ.get("FALTA") or "").split(",") if h]
rodadas = [6*60+11, 9*60+11, 12*60+11, 15*60+11, 18*60+11]  # 02/01: disparos da vigia (06h10...18h10, SP); o cron do GitHub não é confiável
agora = int(time.strftime("%H")) * 60 + int(time.strftime("%M"))
ultima = dia == time.strftime("%Y-%m-%d") and any(
    not [r for r in rodadas if r > agora + 30 and r <= int(h[:2]) * 60 + int(h[3:5]) - 50] for h in falta)
print(1 if ultima else 0)
PY
)
echo "ultima chance: $ULTIMA_CHANCE"
REAL_ULTIMA=$ULTIMA_CHANCE
inicio=$(date +%s)
mkdir -p dados/logs
: > dados/logs/nuvem_dia.txt
etapa(){ awk '
 /tentativa|conserto/ {e="roteiro"} /copywriter/ {e="titulo/gancho"} /checagem de fatos/ {e="checagem de fatos"}
 />> voz/ {e="voz"} />> edi/ {e="edicao"} />> controle/ {e="controle de qualidade"} /trocado/ {e="troca de cena"}
 /^===/ {e="nova pauta"} /PRONTO|REPROVADO/ {e="fim de um video"} /Traceback/ {e="ERRO"} /Not logged in|OAuth/ {e="ERRO login Claude"}
 END{print e}' dados/logs/nuvem_dia.txt; }
rodar(){
  $PY -u pipeline.py >> dados/logs/nuvem_dia.txt 2>&1 &
  PID=$!
  ultima=""
  while kill -0 $PID 2>/dev/null; do
    e=$(etapa); if [ "$e" != "$ultima" ]; then echo "$(( ($(date +%s)-inicio)/60 )) min: $e"; ultima="$e"; fi; sleep 20
  done
  echo "$(( ($(date +%s)-inicio)/60 )) min: $(etapa)"
  $PY -u prontos.py >> dados/logs/nuvem_dia.txt 2>&1
  N=$(find "$BASE/PRONTOS PARA PUBLICAR" -maxdepth 1 -name "* - $DM *.mp4" | wc -l)
}
rodar
NFALTA=$(echo "$FALTA" | tr ',' '\n' | grep -c .)
# 29/12 (dono: nenhum horário sem vídeo, sem erro toda hora): se a 1ª passada não fez todos os horários de HOJE porque as
# pautas caíram na trava de 24 h, faz na hora uma 2ª passada com ULTIMA_CHANCE=1 (melhor pauta disponível sem repetir o
# assunto do mesmo dia; por último, história do Timão). A 1ª passada continua com prioridade para pauta inédita.
if [ "$N" -lt "${NFALTA:-0}" ] && [ "$ULTIMA_CHANCE" != "1" ] && [ "$PRODUZIR_PARA" = "$(date +%F)" ]; then
  echo "2a passada (melhor pauta disponivel): feitos $N de $NFALTA"
  export ULTIMA_CHANCE=1
  rodar
fi
echo "contagem: voz $(grep -c '>> voz' dados/logs/nuvem_dia.txt) | edicao $(grep -c '>> edi' dados/logs/nuvem_dia.txt) | prontos $(grep -c 'PRONTO' dados/logs/nuvem_dia.txt)"
grep -a "conferência das regras falhou" dados/logs/nuvem_*.txt 2>/dev/null | head -2
echo "producao: $(( $(date +%s) - inicio )) s" | tee -a dados/logs/nuvem_dia.txt
echo "videos do dia em PRONTOS: $N"
# 29/12: sem vídeo e com outra cobertura ainda a tempo, não é falha (sem e-mail ao dono); na última chance, é erro
[ "$N" -gt 0 ] || { echo "NENHUM VIDEO PRONTO"; $PY "$GITHUB_WORKSPACE/nuvem/diagnostico.py" dados/logs/nuvem_dia.txt 45;
  [ "$REAL_ULTIMA" = "1" ] && exit 1; echo "a proxima cobertura tenta de novo"; exit 78; }
