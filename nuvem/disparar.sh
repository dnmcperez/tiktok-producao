#!/usr/bin/env bash
# 31/12: dispara a produção na nuvem pela API do GitHub (workflow_dispatch), sem push na main.
# Uso: bash nuvem/disparar.sh "dia=AAAA-MM-DD horas=todos"   (aceita hoje/amanha no lugar da data)
set -e
txt="$1"
hoje=$(TZ=America/Sao_Paulo date +%F); amanha=$(TZ=America/Sao_Paulo date -d tomorrow +%F)
txt=${txt//dia=hoje/dia=$hoje}; txt=${txt//dia=amanha/dia=$amanha}
echo "$txt" | grep -Eq '^dia=[0-9]{4}-[0-9]{2}-[0-9]{2} horas=(todos|[0-9:,]+)( [a-z]+=[a-z0-9]+)*$' || { echo "disparo invalido: $txt"; exit 2; }
for i in 1 2 3 4; do
  gh api -X POST repos/dnmcperez/tiktok-producao/actions/workflows/producao-nuvem.yml/dispatches -f ref=main -f "inputs[disparo]=$txt" && { echo "disparado: $txt"; exit 0; }
  sleep $((i*5))
done
exit 1
