"""Login do Codex da NUVEM (Diogo, 02/01/2027: reserva do roteiro também na nuvem, "de um jeito seguro").
- O login é SÓ da nuvem (o Diogo fez um 2º login numa pasta separada no PC): se algo der errado, o Codex do PC não é afetado.
- No Drive fica só o arquivo CRIPTOGRAFADO (segredos/codex_nuvem.enc). A chave que abre é o segredo CODEX_CHAVE do GitHub.
- Nada é impresso além de ok/sem login. O login renovado pelo Codex volta criptografado ao Drive no fim da rodada.
Uso: python3 nuvem/codex_login.py abrir | fechar"""
import base64
import hashlib
import os
import subprocess
import sys
from pathlib import Path

REMOTO = "gdrive:TikTok_corinthians/segredos/codex_nuvem.enc"
HOME = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex")
AUTH = HOME / "auth.json"
ENC = Path("/tmp/codex_nuvem.enc")
MARCA = Path("/tmp/codex_nuvem.sha")


def fernet():
    from cryptography.fernet import Fernet
    chave = os.environ.get("CODEX_CHAVE", "").strip()
    if not chave:
        return None
    return Fernet(chave.encode())


def abrir():
    f = fernet()
    if not f:
        print("codex: sem chave (reserva Codex desligada nesta rodada)")
        return
    if subprocess.run(["rclone", "copyto", REMOTO, str(ENC)], capture_output=True).returncode or not ENC.exists():
        print("codex: sem login no Drive")
        return
    try:
        dados = f.decrypt(ENC.read_bytes())
    except Exception:
        print("codex: chave não abre o login")
        return
    HOME.mkdir(parents=True, exist_ok=True)
    os.chmod(HOME, 0o700)
    (HOME / "config.toml").write_text('cli_auth_credentials_store = "file"\n', encoding="utf-8")
    AUTH.write_bytes(dados)
    os.chmod(AUTH, 0o600)
    MARCA.write_text(hashlib.sha256(dados).hexdigest())
    ENC.unlink(missing_ok=True)
    print("codex: ok")


def fechar():
    f = fernet()
    if not (f and AUTH.exists()):
        return
    dados = AUTH.read_bytes()
    mudou = hashlib.sha256(dados).hexdigest() != (MARCA.read_text() if MARCA.exists() else "")
    if mudou:  # o Codex renovou o login: guarda a versão nova (senão a antiga vence)
        ENC.write_bytes(f.encrypt(dados))
        r = subprocess.run(["rclone", "copyto", str(ENC), REMOTO], capture_output=True)
        print("codex: login renovado guardado" if r.returncode == 0 else "codex: falhou ao guardar o login renovado")
        ENC.unlink(missing_ok=True)
    AUTH.unlink(missing_ok=True)


if __name__ == "__main__":
    {"abrir": abrir, "fechar": fechar}[sys.argv[1]]()
