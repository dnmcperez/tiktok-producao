"""21/12: o dono liberou as cenas P&B do banco (jogador, torcida; só as escuras ficam fora). A auditoria das decisões
ainda exigia a reprovação de P&B acima de 2 e travava a produção. Até a auditoria do PC/Drive ser atualizada, a nuvem
ajusta só esse item na cópia local. Idempotente."""
import sys
from pathlib import Path
p = Path(sys.argv[1]) / "scripts" / "auditoria_decisoes.py"
s = p.read_text(encoding="utf-8")
velho = """'add("reprovado", f"{pb} cenas em preto' in ler("controle_qualidade.py")"""
novo = """'liberadas pelo dono em 21/12' in ler("controle_qualidade.py")"""
if velho in s:
    p.write_text(s.replace(velho, novo), encoding="utf-8"); print("auditoria: item do P&B atualizado (decisao de 21/12)")
else:
    print("auditoria: item do P&B ja atualizado" if novo in s else "auditoria: item do P&B nao encontrado")
