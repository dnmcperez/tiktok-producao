"""Horários da nuvem que ainda faltam HOJE (dono, 24/12: reserva na própria nuvem, sem publicar o mesmo horário 2 vezes).

Uso: python3 faltando.py <config.json> <pasta com buffer_enviados*.json>
Imprime os horários que faltam, separados por vírgula (vazio = nada a fazer).
- horarios_nuvem_inicio {"19:00": "2026-12-25"}: o horário só vale para a nuvem a partir dessa data.
- Um horário conta como feito se algum buffer_enviados (das rodadas de hoje da nuvem ou do PC) já tem "DD-MM HHhMM".
"""
import json
import sys
import time
from pathlib import Path

cfg = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
import os
# 27/12: dia/horas avulsos (ex.: o PC não fez os da manhã seguinte) vêm do disparo; sem eles, hoje e horarios_nuvem
hoje = os.environ.get("DIA") or time.strftime("%Y-%m-%d")
inicio = cfg.get("horarios_nuvem_inicio") or {}
horas_avulsas = [h for h in (os.environ.get("HORAS") or "").split(",") if h]
# 27/12 (dono: nunca ficar sem publicar): "todos" = os 6 horários do dia; a nuvem faz qualquer um que não esteja no Buffer
if horas_avulsas == ["todos"]:
    horas_avulsas = list(cfg.get("horarios_sugeridos") or [])
horarios = horas_avulsas or [h for h in cfg.get("horarios_nuvem") or [] if (inicio.get(h) or "0000") <= hoje]
agendados = set()
for f in Path(sys.argv[2]).glob("**/buffer_enviados*.json"):
    try:
        agendados |= set(json.loads(f.read_text(encoding="utf-8")))
    except Exception:
        pass
dm = hoje[8:10] + "-" + hoje[5:7]
# o que o Buffer mostra de verdade (buffer_agendados.py, arquivo buffer_real.txt); "ERRO" = não conferiu
real = Path(sys.argv[2], "buffer_real.txt")
no_buffer = set()
if real.exists():
    txt = real.read_text(encoding="utf-8").strip()
    if txt == "ERRO" and horas_avulsas:
        # sem conferir o Buffer, cobrir horário do PC pode duplicar: fica só com os horários da própria nuvem
        lado = [h for h in cfg.get("horarios_nuvem") or [] if (inicio.get(h) or "0000") <= hoje]
        horarios = [h for h in horarios if h in lado]
    no_buffer = {h for h in txt.split(",") if h and txt != "ERRO"}
# só horários que ainda dá tempo de fazer (~50 min de produção + agendar)
agora = time.strftime("%Y-%m-%d %H:%M")
def ainda_da(h):
    if hoje > agora[:10]:
        return True
    hh, mm = int(h[:2]), int(h[3:5])
    lim = hh * 60 + mm - 50
    return hoje == agora[:10] and int(agora[11:13]) * 60 + int(agora[14:16]) <= lim
# 28/12: FORCAR=1 (só por disparo, para trocar um vídeo repetido) faz os horários pedidos mesmo ocupados no Buffer;
# o buffer_publicar não agenda por cima (horário ocupado), e a troca no Buffer é feita à parte
if os.environ.get("FORCAR") == "1" and horas_avulsas:
    no_buffer, agendados = set(), set()
falta = [h for h in horarios if h not in no_buffer and ainda_da(h)
         and not any(k.startswith(f"{dm} {h.replace(':', 'h')}") for k in agendados)]
print(",".join(falta))
