#!/usr/bin/env bash
#
# Abre el tunel SSH a las consolas del broker y lo mantiene abierto.
#
#   ./infra/aws/tunel.sh [ruta-al-pem]
#
# Las consolas no estan publicadas a internet: el security group del broker
# solo acepta trafico desde las instancias de aplicacion. Se llega por aqui.
#
# Dos cosas que este script resuelve y que a mano cuestan:
#
#   1. El tunel se cae solo. Sin trafico, la conexion SSH muere por timeout de
#      red y la consola deja de responder con ERR_CONNECTION_REFUSED, que
#      parece que se cayo el cluster y no es eso. ServerAlive manda un latido
#      cada 30s, y si aun asi se corta, el bucle vuelve a levantarlo.
#
#   2. El 8090 puede estar ocupado. Si en esta maquina corre el cluster local
#      (infra/local/docker-compose.yml), su Kafka UI ya tiene tomado el 8090:
#      el tunel no puede enlazar y, peor, el navegador muestra el cluster
#      LOCAL como si fuera el de la nube. Se detecta y se usa el 8091.
#
# Para cerrarlo: Ctrl-C.

cd "$(dirname "$0")"
source ./comun.sh

PEM="${1:-}"
if [ -z "$PEM" ]; then
  # La misma regla que usa la evidencia: el lab descarga una llave nueva por
  # sesion y el navegador le agrega un sufijo, asi que la fija es la mas vieja.
  PEM="$(ls -t "$HOME"/Downloads/labsuser*.pem 2>/dev/null | head -1)"
fi
[ -n "$PEM" ] && [ -f "$PEM" ] || fatal "No encontre la llave. Pasala como argumento: ./tunel.sh ~/Downloads/labsuser.pem"

[ -f ./entorno-actual.env ] || fatal "No existe entorno-actual.env. Corre antes ./provisionar.sh"
# shellcheck disable=SC1091
. ./entorno-actual.env
[ -n "${BROKER_IP_PUBLICA:-}" ] || fatal "entorno-actual.env no trae BROKER_IP_PUBLICA"

libre() { ! nc -z 127.0.0.1 "$1" >/dev/null 2>&1; }

if libre 8090; then
  PUERTO_KAFKA=8090
else
  PUERTO_KAFKA=8091
  aviso "el 8090 esta ocupado (seguramente el Kafka UI del cluster local)"
  info "la consola de la NUBE va a quedar en el $PUERTO_KAFKA"
fi

PUERTO_RABBIT=15672
libre "$PUERTO_RABBIT" || PUERTO_RABBIT=15674

azul "== Tunel al broker $BROKER_IP_PUBLICA =="
cat <<RUTAS

  Kafka UI    http://localhost:$PUERTO_KAFKA
  RabbitMQ    http://localhost:$PUERTO_RABBIT

El cluster de la nube se llama 'pedidos360'. Si ves 'pedidos360-local',
estas mirando el cluster de tu maquina, no el de AWS.

Ctrl-C para cerrar.

RUTAS

while true; do
  ssh -i "$PEM" \
      -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
      -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -o ServerAliveCountMax=6 \
      -N \
      -L "$PUERTO_KAFKA":localhost:8090 \
      -L "$PUERTO_RABBIT":localhost:15672 \
      ec2-user@"$BROKER_IP_PUBLICA"
  aviso "el tunel se corto, reconectando en 3s..."
  sleep 3
done
