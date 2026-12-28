"""Horários de um dia que JÁ têm post no Buffer (agendado, enviando ou enviado), pela própria API (dono, 27/12:
nenhum horário sem vídeo; a nuvem cobre o que o PC não fez). Uso: python3 buffer_agendados.py <pasta automacao> <AAAA-MM-DD>
Imprime "HH:MM" separados por vírgula (horário de São Paulo, arredondado ao horário da grade mais próximo, até 25 min).
Sem chave ou com erro: imprime "ERRO" (quem chama não produz às cegas). Registro público: só horários, sem títulos."""
import json
import os
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

base, dia = Path(sys.argv[1]).resolve(), sys.argv[2]
sys.path.insert(0, str(base))
os.chdir(base)
try:
    import urllib.request
    # 28/12: chamada direta (importar buffer_publicar puxava módulos que o python do runner não tem)
    def gql(consulta, variaveis):
        req = urllib.request.Request("https://api.buffer.com", method="POST",
                                     data=json.dumps({"query": consulta, "variables": variaveis}).encode(),
                                     headers={"Content-Type": "application/json", "User-Agent": "tiktok-producao/1.0",
                                              "Authorization": "Bearer " + os.environ["BUFFER_TOKEN"]})
        r = json.loads(urllib.request.urlopen(req, timeout=30).read())
        if r.get("errors"):
            raise RuntimeError("graphql")
        return r["data"]
    cfg = json.loads((base / "config.json").read_text(encoding="utf-8"))
    b = cfg.get("buffer") or {}
    grade = cfg.get("horarios_sugeridos") or []
    sp = timezone(timedelta(hours=-3))
    d0 = datetime.fromisoformat(dia).replace(tzinfo=sp)
    ini = d0.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    fim = (d0 + timedelta(days=1)).astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    q = """query($o: OrganizationId!, $c: [ChannelId!]) { posts(first: 100, input: {organizationId: $o,
      filter: {channelIds: $c, status: [scheduled, sending, sent], dueAt: {start: "%s", end: "%s"}}}) {
      edges { node { dueAt status } } } }""" % (ini, fim)
    dados = gql(q, {"o": b["organization_id"], "c": [b["channel_id"]]})
    ocupados = set()
    for e in dados["posts"]["edges"]:
        t = datetime.fromisoformat(e["node"]["dueAt"].replace("Z", "+00:00")).astimezone(sp)
        for h in grade:
            g = d0.replace(hour=int(h[:2]), minute=int(h[3:5]))
            if abs((t - g).total_seconds()) <= 25 * 60:
                ocupados.add(h)
    print(",".join(sorted(ocupados)))
except BaseException as e:  # gql para com SystemExit em erro
    print("ERRO")
    print(f"buffer_agendados: {type(e).__name__}", file=sys.stderr)
