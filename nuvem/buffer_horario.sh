#!/bin/bash
# Agenda no Buffer o vídeo do horário pedido. Registro público: só "agendado ou não"; detalhes vão ao Drive.
cd "$BASE/automacao"
PY=$BASE/venv/bin/python
[ -n "$BUFFER_TOKEN" ] || { echo "SEM CHAVE DO BUFFER (secret BUFFER_TOKEN): video fica so no Drive"; exit 1; }
$PY - <<'PY'
import json; p='config.json'; c=json.load(open(p,encoding='utf-8')); b=c.setdefault('buffer',{}); b['ativo']=True; b['teste']=False
json.dump(c,open(p,'w',encoding='utf-8'),ensure_ascii=False,indent=2)
PY
$PY -u buffer_publicar.py > dados/logs/nuvem_buffer.txt 2>&1
rc=$?
cat dados/logs/nuvem_buffer.txt >> dados/logs/nuvem_horario.txt
if grep -q "Agendado no Buffer" dados/logs/nuvem_buffer.txt; then echo "Buffer: agendado ($(grep -c 'Agendado no Buffer' dados/logs/nuvem_buffer.txt) video)"; else echo "Buffer: NAO agendou (codigo $rc; detalhes no Drive)"; exit 1; fi
