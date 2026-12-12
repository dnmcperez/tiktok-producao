#!/bin/bash
cd "$BASE/automacao"
PY=$BASE/venv/bin/python
export PRODUZIR_PARA=${DIA:-$(date -d tomorrow +%F)}
echo "dia de postagem: $PRODUZIR_PARA"
# o teste nunca agenda nada
$PY - <<'PY'
import json; p='config.json'; c=json.load(open(p,encoding='utf-8')); c.setdefault('buffer',{})['ativo']=False
json.dump(c,open(p,'w',encoding='utf-8'),ensure_ascii=False,indent=2)
PY
inicio=$(date +%s)
mkdir -p dados/logs
$PY pipeline.py 1 2>&1 | tee dados/logs/teste_nuvem.txt
echo "producao: $(( $(date +%s) - inicio )) s" | tee -a dados/logs/teste_nuvem.txt
N=$(find "$BASE/producao" -name "video_final.mp4" -mmin -120 | tee /dev/stderr | wc -l)
[ "$N" -gt 0 ] || { echo "NENHUM VIDEO GERADO"; exit 1; }
