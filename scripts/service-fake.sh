#!/bin/bash
JSON_BODY='{"route_prefix": "/products", "port": 3000}' 
URI="localhost:8500/register"
HOST="127.0.0.1"
PORT=8505
TIMEOUT_UDP=2

echo "Registrando instancia..."
ID=$(curl -s -X POST "$URI" -H "Content-Type: application/json" -d "$JSON_BODY" | jq '.instance_id')

if ! [[ "$ID" =~ ^[0-9]+$ ]]; then
  echo "Error Crítico: No se pudo obtener un 'instance_id' numérico válido. Respuesta recibida: $ID"
  exit 1
fi

echo "Registro exitoso. ID obtenido: $ID"
echo "Iniciando bucle de envío UDP hacia $HOST:$PORT..."

while true
do
  if jq -n --argjson id "$ID" '{"id": $id}' | nc -u -w "$TIMEOUT_UDP" "$HOST" "$PORT" | jq -e . > /dev/null 2>&1; then
    echo "[$(date +%T)] Paquete enviado y confirmado por el servidor."
  else
    echo "[$(date +%T)] Alerta: Paquete enviado pero NO se recibió confirmación (Timeout/Error)."
  fi
  sleep 5
done

