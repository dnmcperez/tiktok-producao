#!/bin/bash
# Vigia barato (dono, 29/12: perceber e corrigir falhas sem depender do e-mail). Lê só o GitHub (público) e imprime
# "OK" quando a última rodada terminou bem e agendou tudo o que faltava; senão, as linhas que importam para investigar.
R=dnmcperez/tiktok-producao
J=$(curl -s "https://api.github.com/repos/$R/actions/workflows/producao-nuvem.yml/runs?per_page=1")
id=$(echo "$J" | python3 -c 'import json,sys;r=json.load(sys.stdin)["workflow_runs"][0];print(r["id"])')
st=$(echo "$J" | python3 -c 'import json,sys;r=json.load(sys.stdin)["workflow_runs"][0];print(r["status"],r["conclusion"],r["created_at"])')
case "$st" in queued*|in_progress*) echo "OK (rodada $id em andamento)"; exit 0;; esac
job=$(curl -s "https://api.github.com/repos/$R/actions/runs/$id/jobs" | python3 -c 'import json,sys;print(json.load(sys.stdin)["jobs"][0]["id"])')
L=$(gh api "repos/$R/actions/jobs/$job/logs" 2>/dev/null | grep -a "no Buffer em\|faltam hoje\|nada a fazer\|2a passada\|contagem\|Buffer:\|NENHUM\|proxima cobertura\|##\[error\]" | grep -v '36;1m' | cut -c30-)
falta=$(echo "$L" | sed -n 's/^horarios que faltam hoje: //p' | head -1)
nf=$( [ -z "$falta" ] || [ "$falta" = "nenhum" ] && echo 0 || echo "$falta" | tr ',' '\n' | grep -c .)
ag=$(echo "$L" | sed -n 's/^Buffer: \([0-9]*\) video.*/\1/p' | head -1); ag=${ag:-0}
oc=$(echo "$L" | sed -n 's/^Buffer: \([0-9]*\) horario.*ocupado.*/\1/p' | head -1); oc=${oc:-0}
if [[ "$st" == completed\ success* ]] && [ $((ag + oc)) -ge "$nf" ]; then echo "OK (rodada $id: faltavam ${falta:-nenhum}, agendados $ag)"; exit 0; fi
echo "ATENCAO rodada $id ($st)"; echo "$L"
