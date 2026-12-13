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
# garante a correção de 12/12 do final da narração (caso o narracao.py do Drive ainda seja o antigo)
$PY - <<'PY'
p='narracao.py'; s=open(p,encoding='utf-8').read()
a='    if i > inicio_busca and not quieto[-1]:\n'
if a in s:
    s=s.replace(a,'    if i > inicio_busca and not quieto[-1] and (len(rms) - 1 - i) * 0.05 <= 0.3:\n',1)
    open(p,'w',encoding='utf-8').write(s); print("final da narracao: ajustado")
else: print("final da narracao: ok")
PY
inicio=$(date +%s)
mkdir -p dados/logs
# repositório público: o registro detalhado (roteiro, pautas) vai só para o Drive; aqui só as etapas
# no registro público só aparece a ETAPA e o minuto (nada do conteúdo do vídeo)
$PY -u pipeline.py 1 > dados/logs/teste_nuvem.txt 2>&1 &
PID=$!
ultima=""
etapa(){ awk '
 /tentativa|conserto/ {e="roteiro (Claude)"} /copywriter/ {e="titulo/gancho"} /checagem de fatos/ {e="checagem de fatos"}
 />> voz/ {e="voz"} />> edi/ {e="edicao"} />> controle/ {e="controle de qualidade"} /trocado/ {e="troca de cena"}
 /^===/ {e="nova pauta"} /PRONTO|REPROVADO/ {e="fim do video"} /Traceback/ {e="ERRO"} /Not logged in/ {e="ERRO login Claude"}
 END{print e}' dados/logs/teste_nuvem.txt; }
while kill -0 $PID 2>/dev/null; do
  e=$(etapa); if [ "$e" != "$ultima" ]; then echo "$(( ($(date +%s)-inicio)/60 )) min: $e"; ultima="$e"; fi; sleep 20
done
echo "$(( ($(date +%s)-inicio)/60 )) min: $(etapa)"
echo "contagem: voz $(grep -c '>> voz' dados/logs/teste_nuvem.txt) | edicao $(grep -c '>> edi' dados/logs/teste_nuvem.txt) | roteiro $(grep -cE 'tentativa|conserto' dados/logs/teste_nuvem.txt)"
echo "producao: $(( $(date +%s) - inicio )) s" | tee -a dados/logs/teste_nuvem.txt
N=$(find "$BASE/producao" -name "video_final.mp4" -mmin -120 | wc -l); echo "videos gerados: $N"
[ "$N" -gt 0 ] || { echo "NENHUM VIDEO GERADO"; exit 1; }
