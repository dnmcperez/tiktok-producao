#!/bin/bash
set -e
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ffmpeg fonts-dejavu-core libgl1 libglib2.0-0 unzip >/dev/null
curl -fsSL https://rclone.org/install.sh | sudo bash >/dev/null 2>&1 || true
rclone version | head -1
sudo npm install -g @anthropic-ai/claude-code --silent
claude --version
# 02/01/2027: Codex = reserva do roteiro quando o Claude falha (login da nuvem vem criptografado do Drive: codex_login.py)
sudo npm install -g @openai/codex --silent || echo "codex: instalação falhou (reserva segue pelo Gemini)"
python3 -m pip install -q cryptography 2>/dev/null || true
sudo mkdir -p /home/ubuntu && sudo chown "$USER" /home/ubuntu
mkdir -p "$BASE/producao" "$BASE/banco" "$BASE/PRONTOS PARA PUBLICAR" "$BASE/testes/hyperframes" /home/ubuntu/.claude-pessoal
