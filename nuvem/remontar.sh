#!/bin/bash
# Remonta um vídeo de teste já feito, com o MESMO áudio (voz separada da música) e o código atual do Drive.
set -e
OUT="gdrive:TikTok_corinthians/teste_nuvem/remontagem_$(date +%Y-%m-%d_%H%M)"
trap 'rclone copy /tmp/remontar_log.txt "$OUT" 2>/dev/null; rclone copy /tmp/demucs_log.txt "$OUT" 2>/dev/null' EXIT
SRC=$(head -1 nuvem/remontar.txt)            # pasta dentro de teste_nuvem
NOME=$(basename "$SRC"); DIA=$(basename "$(dirname "$SRC")")
DEST="$BASE/producao/$DIA/$NOME"; PY=$BASE/venv/bin/python
rclone copy "gdrive:TikTok_corinthians/teste_nuvem/$SRC" "$DEST" --exclude "corte_*"
echo "pasta baixada"
# voz sem a música antiga (o áudio original não foi guardado no Drive)
ffmpeg -hide_banner -loglevel error -y -i "$DEST/video_final.mp4" -vn -ac 2 -ar 44100 /tmp/aud.wav
$BASE/venv/bin/pip install -q torch torchaudio --index-url https://download.pytorch.org/whl/cpu
$BASE/venv/bin/pip install -q demucs soundfile
a=$(date +%s); $BASE/venv/bin/demucs --two-stems=vocals -n htdemucs_ft -o /tmp/sep /tmp/aud.wav > /tmp/demucs_log.txt 2>&1
echo "voz separada em $(( $(date +%s)-a )) s"
ffmpeg -hide_banner -loglevel error -y -i /tmp/sep/htdemucs_ft/aud/vocals.wav -ac 1 -ar 24000 -c:a pcm_s16le "$DEST/narracao.wav"
mv "$DEST/video_final.mp4" /tmp/video_antigo.mp4
# linha 2 = do_zero: escolhe as cenas de novo (momentos das imagens recalculados)
[ "$(sed -n 2p nuvem/remontar.txt)" = "do_zero" ] && rm -f "$DEST/cortes.json" "$DEST/cenas_recusadas.json"
cd "$BASE/automacao"
$PY - "$DEST" <<'PY'
import json, sys, pathlib, urllib.request
d = pathlib.Path(sys.argv[1]); nome = d.name
linhas = json.loads(pathlib.Path("dados/remontar_linhas.json").read_text(encoding="utf-8")).get(nome, [])
for arq in ("roteiro.json", "cortes.json"):
    p = d / arq; j = json.loads(p.read_text(encoding="utf-8"))
    itens = (j.get("graficos") or []) if arq == "roteiro.json" else [c["grafico"] for c in j if c.get("grafico")]
    for g in itens:
        if g.get("tipo") == "contrato" and linhas: g["linhas"] = linhas
        f = g.get("foto") or {}
        if f.get("arquivo") and not pathlib.Path(f["arquivo"]).exists():
            pathlib.Path(f["arquivo"]).parent.mkdir(parents=True, exist_ok=True)
            try:
                req = urllib.request.Request(f["url"], headers={"User-Agent": "Mozilla/5.0"})
                pathlib.Path(f["arquivo"]).write_bytes(urllib.request.urlopen(req, timeout=30).read())
            except Exception as e: print("foto nao baixou:", str(e)[:60])
    p.write_text(json.dumps(j, ensure_ascii=False, indent=1), encoding="utf-8")
print("contrato com", len(linhas), "linhas")
PY
a=$(date +%s); $PY -c "import edicao,sys; edicao.remontar(sys.argv[1], [])" "$DEST" > /tmp/remontar_log.txt 2>&1 || { tail -5 /tmp/remontar_log.txt | cut -c1-120; exit 1; }
echo "remontado em $(( $(date +%s)-a )) s"
rclone copy "$DEST/video_final.mp4" "$OUT" && rclone copy /tmp/remontar_log.txt "$OUT" && rclone copyto "$DEST/narracao.wav" "$OUT/narracao_voz.wav"
echo "enviado ao Drive (teste_nuvem/remontagem_...)"
