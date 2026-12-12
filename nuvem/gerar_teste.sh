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
# garante que o claude -p da nuvem use o token do dono (caso o roteiro.py do Drive ainda seja o antigo)
$PY - <<'PY'
p='roteiro.py'; s=open(p,encoding='utf-8').read()
a='    amb = {k: v for k, v in os.environ.items() if not k.upper().startswith(("CLAUDE", "ANTHROPIC"))}\n'
if 'CLAUDE_CODE_OAUTH_TOKEN' not in s and a in s:
    s=s.replace(a, a+'    if os.environ.get("CLAUDE_CODE_OAUTH_TOKEN"):\n        amb["CLAUDE_CODE_OAUTH_TOKEN"] = os.environ["CLAUDE_CODE_OAUTH_TOKEN"]\n',1)
    open(p,'w',encoding='utf-8').write(s); print("login do Claude: ajustado")
else: print("login do Claude: ok")
PY
inicio=$(date +%s)
mkdir -p dados/logs
# repositório público: o registro detalhado (roteiro, pautas) vai só para o Drive; aqui só as etapas
$PY pipeline.py 1 > dados/logs/teste_nuvem.txt 2>&1
grep -E "^ *>> |Traceback|Not logged in" dados/logs/teste_nuvem.txt | sort | uniq -c | cut -c1-100
echo "producao: $(( $(date +%s) - inicio )) s" | tee -a dados/logs/teste_nuvem.txt
N=$(find "$BASE/producao" -name "video_final.mp4" -mmin -120 | wc -l); echo "videos gerados: $N"
[ "$N" -gt 0 ] || { echo "NENHUM VIDEO GERADO"; exit 1; }
