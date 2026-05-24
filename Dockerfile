# Usa la imagen oficial de mitmproxy (basada en Debian)
FROM mitmproxy/mitmproxy:10.2.4

# Cambia a root temporalmente para instalar paquetes
USER root

# Actualiza e instala adb (Android platform tools) y dos2unix (para evitar problemas de saltos de línea en Windows)
RUN apt-get update && \
    apt-get install -y adb dos2unix && \
    rm -rf /var/lib/apt/lists/*

# Prepara el directorio de persistencia
RUN mkdir -p /data && chown mitmproxy:mitmproxy /data

# Copia el script de inicio
COPY entrypoint.sh /usr/local/bin/entrypoint.sh

# Convierte el script a formato Unix por si fue editado en Windows, y dale permisos de ejecución
RUN dos2unix /usr/local/bin/entrypoint.sh && \
    chmod +x /usr/local/bin/entrypoint.sh

# Vuelve al usuario no privilegiado que usa la imagen original de mitmproxy
RUN mkdir -p /home/mitmproxy/.mitmproxy && chown -R mitmproxy:mitmproxy /home/mitmproxy/.mitmproxy
USER mitmproxy

# Expone los puertos (8888 para el proxy, 9999 para el panel web)
EXPOSE 8888 9999

# Define el script de inicio personalizado
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
