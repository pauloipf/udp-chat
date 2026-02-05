#!/usr/bin/env bash
set -euo pipefail

if ! command -v ip >/dev/null 2>&1; then
  echo "Erro: 'ip' nao encontrado."
  exit 1
fi
if ! command -v nc >/dev/null 2>&1; then
  echo "Erro: 'nc' (netcat-openbsd) nao encontrado."
  exit 1
fi

read -rp "Porta UDP (ex: 5000): " PORT
read -rp "Seu nick: " NICK

mapfile -t IFACES < <(
  ip -o -4 addr show | awk '
  {
    brd=""; ip="";
    for (i=1;i<=NF;i++){
      if ($i=="inet") ip=$(i+1);
      if ($i=="brd") brd=$(i+1);
    }
    if (brd!="") print $2 " " ip " " brd;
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
SRC_IP=$(awk '{print $2}' <<<"$CHOSEN" | cut -d/ -f1)
BCAST=$(awk '{print $3}' <<<"$CHOSEN")

cleanup() {
  if [ -n "${LISTENER_PID:-}" ]; then
    kill "$LISTENER_PID" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT INT TERM

echo "Iniciando listener em UDP :$PORT (Linux)."
(
  while true; do
    nc -u -l -p "$PORT" -s "$SRC_IP" | while IFS= read -r LINE; do
      printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$LINE"
    done
  done
) &
LISTENER_PID=$!

echo "Digite mensagens. Use /quit para sair."
while true; do
  read -r LINE
  if [ "${LINE}" = "/quit" ]; then
    break
  fi
  TS="$(date '+%Y-%m-%d %H:%M:%S')"
  printf '%s\n' "[$TS] [$NICK] $LINE" | nc -u -w1 -b "$BCAST" "$PORT"
done
