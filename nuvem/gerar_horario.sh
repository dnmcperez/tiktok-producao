#!/bin/bash
# Produz vídeos avulsos para um dia e um ou mais horários (nuvem/disparar_horario.txt: dia=AAAA-MM-DD, hora=19:00,21:00)
# e deixa em PRONTOS com o horário no nome. O PC precisa ter esses horários reservados (JA PUBLICADOS) para não duplicar.
cd "$BASE/automacao"
PY=$BASE/venv/bin/python
[ -f "$GITHUB_WORKSPACE/nuvem/disparar_horario.txt" ] || { echo "sem pedido de horario"; exit 1; }
DIA=$(sed -n 's/^dia=//p' "$GITHUB_WORKSPACE/nuvem/disparar_horario.txt" | tr -d '\r ')
HORAS=$(sed -n 's/^hora=//p' "$GITHUB_WORKSPACE/nuvem/disparar_horario.txt" | tr -d '\r ')
export PRODUZIR_PARA=$DIA HORAS
echo "dia de postagem: $DIA $HORAS"
# só os horários pedidos (comum.py, no servidor, usa horarios_nuvem); o Buffer entra no passo seguinte
$PY - <<'PY'
import json, os; p='config.json'; c=json.load(open(p,encoding='utf-8'))
c.setdefault('buffer',{})['ativo']=False
c['horarios_nuvem']=os.environ['HORAS'].split(','); c['horarios_nuvem_desde']=''
json.dump(c,open(p,'w',encoding='utf-8'),ensure_ascii=False,indent=2)
PY
# pautas do PC vêm sem vídeo: reprovadas não são retomadas; as aprovadas entram na trava de assunto repetido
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
inicio=$(date +%s)
mkdir -p dados/logs
$PY -u pipeline.py > dados/logs/nuvem_horario.txt 2>&1 &
PID=$!
ultima=""
etapa(){ awk '
 /tentativa|conserto/ {e="roteiro"} /copywriter/ {e="titulo/gancho"} /checagem de fatos/ {e="checagem de fatos"}
 />> voz/ {e="voz"} />> edi/ {e="edicao"} />> controle/ {e="controle de qualidade"} /trocado/ {e="troca de cena"}
 /^===/ {e="nova pauta"} /PRONTO|REPROVADO/ {e="fim de um video"} /Traceback/ {e="ERRO"} /Not logged in|OAuth/ {e="ERRO login Claude"}
 END{print e}' dados/logs/nuvem_horario.txt; }
while kill -0 $PID 2>/dev/null; do
  e=$(etapa); if [ "$e" != "$ultima" ]; then echo "$(( ($(date +%s)-inicio)/60 )) min: $e"; ultima="$e"; fi; sleep 20
done
echo "$(( ($(date +%s)-inicio)/60 )) min: $(etapa)"
echo "contagem: voz $(grep -c '>> voz' dados/logs/nuvem_horario.txt) | edicao $(grep -c '>> edi' dados/logs/nuvem_horario.txt) | prontos $(grep -c 'PRONTO' dados/logs/nuvem_horario.txt)"
grep -a "conferência das regras falhou" dados/logs/nuvem_*.txt 2>/dev/null | head -2
echo "producao: $(( $(date +%s) - inicio )) s" | tee -a dados/logs/nuvem_horario.txt
$PY -u prontos.py >> dados/logs/nuvem_horario.txt 2>&1
N=$(find "$BASE/PRONTOS PARA PUBLICAR" -maxdepth 1 -name "* - $(date -d "$DIA" +%d-%m) *.mp4" | wc -l)
echo "videos em PRONTOS para o dia pedido: $N"
[ "$N" -gt 0 ] || { echo "NENHUM VIDEO PRONTO"; $PY "$GITHUB_WORKSPACE/nuvem/diagnostico.py" dados/logs/nuvem_horario.txt 45; exit 1; }
