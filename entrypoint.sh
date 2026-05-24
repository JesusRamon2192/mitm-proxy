#!/bin/bash
# Evita continuar si un comando falla gravemente
set -e

# Archivo de log en texto plano
LOG_FILE="/data/traffic_log.txt"

# Asegurar que data exista (aunque ya está en Dockerfile/volumen)
mkdir -p /data

# Función para imprimir y guardar log simultáneamente
log() {
    local msg="[$(date +'%Y-%m-%d %H:%M:%S')] $1"
    echo -e "$msg" | tee -a "$LOG_FILE"
}

log "==========================================="
log "Iniciando contenedor MITM Proxy + ADB"
log "==========================================="

log "Versión de ADB instalada:"
adb version | tee -a "$LOG_FILE"

# Configuración del host objetivo
ADB_HOST="${ADB_HOST:-host.docker.internal}"
ADB_PORT="${PUERTO:-5555}"
TARGET="$ADB_HOST:$ADB_PORT"

log "Intentando conectar ADB al host en $TARGET..."

# Limpia cualquier servidor huérfano para evitar cuelgues
adb kill-server

# Intenta conectar y captura la salida sin fallar el script si hay error
CONNECT_OUT=$(adb connect "$TARGET" 2>&1) || true
log "Salida de adb connect: $CONNECT_OUT"

# Validación de la conexión
if echo "$CONNECT_OUT" | grep -qi "connected to"; then
    log "✅ ADB conectado exitosamente a $TARGET"
    
    log "Dispositivos detectados:"
    adb devices | tee -a "$LOG_FILE"
    
    log "Consultando el proxy actual del dispositivo (settings get global http_proxy):"
    PROXY_CONF=$(adb -s "$TARGET" shell settings get global http_proxy 2>&1) || true
    log "=> $PROXY_CONF"

    # Configurar proxy automáticamente a través de ADB con puerto inverso
    log "Configurando reenvío de puertos (adb reverse tcp:8888 tcp:8888)..."
    adb -s "$TARGET" reverse tcp:8888 tcp:8888 || true

    log "Configurando el proxy global en Android a 127.0.0.1:8888..."
    adb -s "$TARGET" shell settings put global http_proxy 127.0.0.1:8888 || true

    # Verificar el cambio
    NUEVO_PROXY=$(adb -s "$TARGET" shell settings get global http_proxy 2>&1) || true
    log "=> Nuevo proxy configurado: $NUEVO_PROXY"
else
    log "❌ Error: ADB no pudo conectarse a $TARGET"
    log "⚠️ CONTINUANDO con la ejecución de mitmweb a pesar de la falla de ADB. (Revisar si el puerto 5555 está expuesto en BlueStacks o si host.docker.internal es accesible)"
fi

log "-------------------------------------------"
log "Iniciando servidor mitmweb..."
log "=> Proxy en el puerto 8888"
log "=> Web UI en el puerto 9999"
log "=> Tráfico persistido en /data/traffic.mitm"
log "=> Log en texto plano guardándose en $LOG_FILE"
log "-------------------------------------------"

# Inicia mitmweb
# --listen-host 0.0.0.0 : Escucha tráfico proxy desde cualquier interfaz
# --listen-port 8888 : Puerto del proxy
# --web-host 0.0.0.0 : Expone el panel web
# --web-port 9999 : Puerto del web UI
# --set block_global=false : Impide que mitmproxy bloquee conexiones de direcciones IP no locales (necesario al estar en docker)
# --save-stream-file +/data/traffic.mitm : Guarda todo el tráfico en archivo persistente (+ significa append)
# --set flow_detail=2 : Permite que stdout imprima el flujo en texto incluyendo cabeceras, o 1 para más simplificado.
# --ignore-hosts : Omite interceptar dominios conflictivos como Google Play y BlueStacks
mitmweb \
    --listen-host 0.0.0.0 \
    --listen-port 8888 \
    --web-host 0.0.0.0 \
    --web-port 9999 \
    --set block_global=false \
    --save-stream-file +/data/traffic.mitm \
    --set flow_detail=2 \
    --ignore-hosts '.*google.*' \
    --ignore-hosts '.*gstatic.*' \
    --ignore-hosts '.*googleapis.*' \
    --ignore-hosts '.*bluestacks.*' \
    2>&1 | tee -a "$LOG_FILE"
