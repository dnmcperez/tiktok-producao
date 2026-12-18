# tiktok-producao
Roda a produção dos vídeos no GitHub Actions (grátis) enquanto a máquina da Oracle não sai.
O código e o banco de cenas vêm do Google Drive (o PC manda sozinho em cada rodada). Este repositório só guarda as rotinas.
Segredos (Settings > Secrets and variables > Actions): RCLONE_CONF, GEMINI_API_KEY, CLAUDE_CODE_OAUTH_TOKEN e BUFFER_TOKEN (usado pelo "Produzir e agendar 1 horario na nuvem", disparado por nuvem/disparar_horario.txt).
Nada de artefatos: o armazenamento do Actions da conta está cheio, o resultado vai ao Drive.
