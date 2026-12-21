"""Diagnóstico seguro para o log PÚBLICO (dono, 12/12: nada pode vazar).
Mostra só a estrutura das últimas linhas do registro: palavras técnicas de uma lista fixa e números;
qualquer outra palavra (nomes, títulos, textos) vira '·'. O registro completo vai só para o Drive."""
import re, sys
PERMITIDAS = set("""
pauta pautas nova novo roteiro roteiros checagem fatos fato conferidos conferido reprovado reprovada reprovou aprovado aprovada
ok atencao revisar trava assunto repetido repetida sem nenhuma nenhum meta dia dias horario horarios video videos voz edicao
controle qualidade cota limite erro falhou falha tentativa tentativas conserto pronto prontos fim parando parou desistindo
login logged not oauth timeout esgotou esgotada vazia vazio lista noticias noticia candidatas candidata descartada descartadas
filtro feminino promessa resolvida pessoa tema publicados publicado buffer claude gemini copywriter titulo gancho regras
conferência conferencia auditoria pulando pulada pula ja já feito feitos fora proximo próximo outra outro troca trocado
traceback error exception keyerror valueerror typeerror filenotfounderror runtimeerror timeouterror jsondecodeerror
de do da em para por com e ou a o os as no na ao """.split())
def limpar(l):
    out = []
    for t in re.findall(r"[A-Za-zÀ-ÿ_]+|\d+(?:[.,]\d+)?|[=>!\-:/%()]+", l):
        out.append(t if (t[0].isdigit() or not t[0].isalpha() or t.lower() in PERMITIDAS) else "·")
    s = re.sub(r"(· ?){2,}", "·· ", " ".join(out))
    return s.strip()
linhas = [l for l in open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines() if l.strip()]
print("diagnostico (ultimas linhas, so palavras tecnicas):")
for l in linhas[-int(sys.argv[2] if len(sys.argv) > 2 else 25):]:
    print("  |", limpar(l)[:160])
