#!/bin/bash
# Este script se inyecta en el contenedor para instalar el certificado de mitmproxy
# como un certificado de SISTEMA (System CA) en el dispositivo Android.

set -e

echo "================================================="
echo " Instalando Certificado MITM como SYSTEM CA"
echo "================================================="

# 1. Obtener el hash del certificado
CERT_PEM="$HOME/.mitmproxy/mitmproxy-ca-cert.pem"

if [ ! -f "$CERT_PEM" ]; then
    echo "❌ Error: No se encontró el certificado en $CERT_PEM"
    echo "Asegúrate de que mitmweb haya iniciado correctamente al menos una vez."
    exit 1
fi

HASH=$(openssl x509 -inform PEM -subject_hash_old -in "$CERT_PEM" | head -1)
HASHED_FILE="/tmp/$HASH.0"

echo "[1/4] Preparando certificado ($HASH.0)..."
cat "$CERT_PEM" > "$HASHED_FILE"

echo "[2/4] Enviando certificado temporalmente al dispositivo..."
adb push "$HASHED_FILE" /data/local/tmp/ > /dev/null

echo "[3/4] Obteniendo permisos root y montando sistema de archivos..."
# Intentamos adb root por si acaso (es común en emuladores)
adb root 2>/dev/null || true
sleep 2

# Remontar particiones del sistema como lectura/escritura. 
# BlueStacks no tiene binario 'su', pero 'adb root' ya nos da los permisos necesarios.
adb shell "mount -o rw,remount /system || mount -o rw,remount /" || true

echo "[4/4] Copiando a CA Certs del sistema y aplicando permisos..."
adb shell "cp /data/local/tmp/$HASH.0 /system/etc/security/cacerts/" || {
    echo "❌ Falló la copia. Asegúrate de tener ROOT habilitado en los ajustes de BlueStacks."
    exit 1
}
adb shell "chmod 644 /system/etc/security/cacerts/$HASH.0"

echo "✅ ¡Certificado instalado EXITOSAMENTE como CA del Sistema!"
echo "   Ya no necesitas poner PIN en la pantalla de bloqueo."
echo "   (Recomendación: Reinicia BlueStacks para aplicar cambios de manera limpia)"
echo "================================================="
