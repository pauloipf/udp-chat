# UDP Chat (Broadcast)

## Linux (ip + netcat-openbsd)

1. Torne executavel o script:
   - `chmod +x /Users/pauloperuzzo/Documents/udp-chat/udp-chat-linux.sh`
2. Rode:
   - `/Users/pauloperuzzo/Documents/udp-chat/udp-chat-linux.sh`
3. Informe a porta, o nick e selecione a interface.
4. Digite mensagens. Use `/quit` para sair.

## macOS (ifconfig + nc)

1. Torne executavel o script:
   - `chmod +x /Users/pauloperuzzo/Documents/udp-chat/udp-chat-macos.sh`
2. Rode:
   - `/Users/pauloperuzzo/Documents/udp-chat/udp-chat-macos.sh`
3. Informe a porta, o nick e selecione a interface.
4. Digite mensagens. Use `/quit` para sair.

## Windows (PowerShell)

1. Execute no PowerShell:
   - `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`
   - `& "C:\Users\pauloperuzzo\Documents\udp-chat\udp-chat-windows.ps1"`
2. Informe a porta, o nick e selecione a interface.
3. Digite mensagens. Use `/quit` para sair.

## Observacoes

- Para comunicacao entre sistemas, use a mesma porta e esteja na mesma sub-rede.
- Alguns firewalls podem bloquear UDP broadcast; libere a porta se necessario.
