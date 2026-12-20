#!/bin/bash
# Produz 1 vídeo para um horário só (nuvem/disparar_horario.txt) e deixa ele em PRONTOS com esse horário no nome.
# O PC reserva o mesmo horário (arquivo "publicado DD-MM HHhMM - RESERVADO..." em JA PUBLICADOS) para não duplicar.
cd "$BASE/automacao"
PY=$BASE/venv/bin/python
[ -f "$GITHUB_WORKSPACE/nuvem/disparar_horario.txt" ] || { echo "sem pedido de horario"; exit 1; }
DIA=$(sed -n 's/^dia=//p' "$GITHUB_WORKSPACE/nuvem/disparar_horario.txt")
HORA=$(sed -n 's/^hora=//p' "$GITHUB_WORKSPACE/nuvem/disparar_horario.txt")
export PRODUZIR_PARA=$DIA HORA_ALVO=$HORA
echo "dia de postagem: $DIA $HORA"
# o Buffer só entra no passo seguinte, separado (se faltar a chave, o vídeo fica pronto no Drive)
$PY - <<'PY'
import json; p='config.json'; c=json.load(open(p,encoding='utf-8')); c.setdefault('buffer',{})['ativo']=False
json.dump(c,open(p,'w',encoding='utf-8'),ensure_ascii=False,indent=2)
PY
# pautas reprovadas do PC vêm sem áudio/vídeo: na nuvem não retoma, só pauta nova
rm -rf "$BASE"/producao/*/REVISAR_* 2>/dev/null
# ocupa os outros horários do dia (são do PC) para o vídeo cair só no horário pedido
$PY - <<'PY'
import json, os
from datetime import date
from pathlib import Path
c = json.load(open('config.json', encoding='utf-8'))
dia, alvo = date.fromisoformat(os.environ['PRODUZIR_PARA']), os.environ['HORA_ALVO']
pub = Path(os.environ['BASE']) / 'PRONTOS PARA PUBLICAR' / 'JA PUBLICADOS'; pub.mkdir(parents=True, exist_ok=True)
for h in c['horarios_sugeridos']:
    if h != alvo:
        (pub / f"publicado {dia:%d-%m} {h.replace(':','h')} - horario do PC.mp4").touch()
print("outros horarios reservados para o PC")
PY
inicio=$(date +%s)
mkdir -p dados/logs
$PY -u pipeline.py 1 > dados/logs/nuvem_horario.txt 2>&1 &
PID=$!
ultima=""
etapa(){ awk '
 /tentativa|conserto/ {e="roteiro (Claude)"} /copywriter/ {e="titulo/gancho"} /checagem de fatos/ {e="checagem de fatos"}
 />> voz/ {e="voz"} />> edi/ {e="edicao"} />> controle/ {e="controle de qualidade"} /trocado/ {e="troca de cena"}
 /^===/ {e="nova pauta"} /PRONTO|REPROVADO/ {e="fim do video"} /Traceback/ {e="ERRO"} /Not logged in/ {e="ERRO login Claude"}
 END{print e}' dados/logs/nuvem_horario.txt; }
while kill -0 $PID 2>/dev/null; do
  e=$(etapa); if [ "$e" != "$ultima" ]; then echo "$(( ($(date +%s)-inicio)/60 )) min: $e"; ultima="$e"; fi; sleep 20
done
echo "$(( ($(date +%s)-inicio)/60 )) min: $(etapa)"
echo "contagem: voz $(grep -c '>> voz' dados/logs/nuvem_horario.txt) | edicao $(grep -c '>> edi' dados/logs/nuvem_horario.txt) | roteiro $(grep -cE 'tentativa|conserto' dados/logs/nuvem_horario.txt)"
echo "producao: $(( $(date +%s) - inicio )) s" | tee -a dados/logs/nuvem_horario.txt
# pasta PRONTOS com o horário no nome (o pipeline sozinho não chama o prontos.py; no PC é o rodar_dia)
$PY -u prontos.py >> dados/logs/nuvem_horario.txt 2>&1
ALVO="$(date -d "$DIA" +%d-%m) ${HORA/:/h}"
N=$(find "$BASE/PRONTOS PARA PUBLICAR" -maxdepth 1 -name "* - $ALVO - *.mp4" | wc -l)
echo "videos em PRONTOS no horario pedido: $N"
[ "$N" -gt 0 ] || { echo "NENHUM VIDEO NO HORARIO PEDIDO"; exit 1; }
