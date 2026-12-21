# Scantruck Suporte

Programa de acesso remoto da Scantruck Ferramentas (https://scantruck.com.br).

É uma versão modificada do [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.0, distribuída sob a mesma licença, a GNU AGPL-3.0 (arquivo `LICENCE`). RustDesk é de Purslane Tech Pte. Ltd.; este projeto não é oficial nem endossado por eles.

## O que foi modificado (dezembro de 2026)

- Nome, logo, ícones e cores
- Servidor e chave pública padrão (`suporte.scantruck.com.br`)
- Montagem automática para Windows x64 e Android arm64 (`.github/workflows/montar.yml`)
- Aviso da Scantruck na janela de privacidade, botão de tela preta na barra, envio de arquivos mais rápido, botão do WhatsApp e dados do computador
- `libs/hbb_common` incluída diretamente no repositório (original: https://github.com/rustdesk/hbb_common, commit 229b904508364c8997aad0fb5af57effac859f60)
