#!/bin/bash
set -e
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ffmpeg fonts-dejavu-core libgl1 libglib2.0-0 unzip >/dev/null
curl -fsSL https://rclone.org/install.sh | sudo bash >/dev/null 2>&1 || true
rclone version | head -1
sudo npm install -g @anthropic-ai/claude-code --silent
claude --version
sudo mkdir -p /home/ubuntu && sudo chown "$USER" /home/ubuntu
mkdir -p "$BASE/producao" "$BASE/banco" "$BASE/PRONTOS PARA PUBLICAR" "$BASE/testes/hyperframes" /home/ubuntu/.claude-pessoal
