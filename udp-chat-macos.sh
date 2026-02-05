#!/usr/bin/env bash
set -euo pipefail

if ! command -v ifconfig >/dev/null 2>&1; then
  echo "Erro: 'ifconfig' nao encontrado."
  exit 1
fi
if ! command -v nc >/dev/null 2>&1; then
  echo "Erro: 'nc' (netcat) nao encontrado."
  exit 1
fi

read -rp "Porta UDP (ex: 5000): " PORT
read -rp "Seu nick: " NICK

IFACES=()
while IFS= read -r line; do
  IFACES+=("$line")
done < <(
  ifconfig | awk '
  /^[a-z0-9]+: / { iface=$1; sub(":", "", iface) }
  /inet / && /broadcast/ {
    for (i=1;i<=NF;i++){
      if ($i=="inet") ip=$(i+1);
      if ($i=="broadcast") brd=$(i+1);
    }
    if (brd!="") print iface " " ip " " brd;
  }'
)

if [ "${#IFACES[@]}" -eq 0 ]; then
  echo "Nenhuma interface com broadcast encontrada."
  exit 1
fi

echo "Interfaces com broadcast:"
i=1
for line in "${IFACES[@]}"; do
  ifname=$(awk '{print $1}' <<<"$line")
  ipaddr=$(awk '{print $2}' <<<"$line")
  brd=$(awk '{print $3}' <<<"$line")
  echo "[$i] $ifname  IP:$ipaddr  BCAST:$brd"
  i=$((i+1))
done

read -rp "Escolha o numero da interface: " SEL
INDEX=$((SEL-1))
if [ "$INDEX" -lt 0 ] || [ "$INDEX" -ge "${#IFACES[@]}" ]; then
  echo "Selecao invalida."
  exit 1
fi

CHOSEN="${IFACES[$INDEX]}"
BCAST=$(awk '{print $3}' <<<"$CHOSEN")

cleanup() {
  if [ -n "${LISTENER_PID:-}" ]; then
    kill "$LISTENER_PID" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT INT TERM

echo "Iniciando listener em UDP :$PORT (macOS)."
(
  while true; do
    nc -u -l "$PORT"
  done
) &
LISTENER_PID=$!

echo "Digite mensagens. Use /quit para sair."
while true; do
  read -r LINE
  if [ "${LINE}" = "/quit" ]; then
    break
  fi
  printf '%s\n' "[$NICK] $LINE" | nc -u -w1 -b "$BCAST" "$PORT"
done
