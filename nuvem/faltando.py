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
hoje = time.strftime("%Y-%m-%d")
inicio = cfg.get("horarios_nuvem_inicio") or {}
horarios = [h for h in cfg.get("horarios_nuvem") or [] if (inicio.get(h) or "0000") <= hoje]
agendados = set()
for f in Path(sys.argv[2]).glob("**/buffer_enviados*.json"):
    try:
        agendados |= set(json.loads(f.read_text(encoding="utf-8")))
    except Exception:
        pass
dm = time.strftime("%d-%m")
falta = [h for h in horarios if not any(k.startswith(f"{dm} {h.replace(':', 'h')}") for k in agendados)]
print(",".join(falta))
