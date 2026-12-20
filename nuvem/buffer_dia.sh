#!/bin/bash
# Agenda no Buffer os vídeos da nuvem. Registro público: só a contagem; detalhes vão ao Drive.
cd "$BASE/automacao"
PY=$BASE/venv/bin/python
[ -n "$BUFFER_TOKEN" ] || { echo "SEM CHAVE DO BUFFER (secret BUFFER_TOKEN)"; exit 1; }
$PY - <<'PY'
import json; p='config.json'; c=json.load(open(p,encoding='utf-8')); b=c.setdefault('buffer',{}); b['ativo']=True; b['teste']=False
json.dump(c,open(p,'w',encoding='utf-8'),ensure_ascii=False,indent=2)
PY
$PY -u buffer_publicar.py > dados/logs/nuvem_buffer.txt 2>&1
rc=$?
cat dados/logs/nuvem_buffer.txt >> dados/logs/nuvem_dia.txt
n=$(grep -c "Agendado no Buffer" dados/logs/nuvem_buffer.txt)
echo "Buffer: $n video(s) agendado(s) (codigo $rc)"
[ "$n" -gt 0 ] || exit 1
