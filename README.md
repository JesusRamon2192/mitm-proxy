# MITM Proxy + ADB Dockerizado

Esta es la solución lista para producción local que levanta un entorno con **mitmweb** configurado y automatiza la conexión hacia un emulador Android (como BlueStacks) en Windows.

## Instrucciones Exactas de Ejecución

1. Asegúrate de tener **Docker Desktop** iniciado y corriendo en tu Windows.
2. Abre **BlueStacks** y confirma que "Android Debug Bridge" (ADB) esté habilitado, exponiendo el puerto `5555` en localhost (`127.0.0.1:5555`).
3. Abre una terminal (PowerShell o CMD) en la carpeta donde están estos archivos (`c:\Users\Jesus Ramon\Documents\OneDrive\Dev\hacking\ConexxionMITM`).
4. Genera y levanta el contenedor en segundo plano ejecutando:
   ```bash
   docker-compose up --build -d
   ```
5. Para observar el tráfico en tiempo real y validar si la conexión ADB fue exitosa, visualiza los logs del contenedor con:
   ```bash
   docker logs -f mitmproxy_adb
   ```
6. Abre tu navegador web en Windows e ingresa a: **[http://localhost:9999](http://localhost:9999)** para acceder al panel de **mitmweb**.
7. Todo el tráfico interceptado se guardará automáticamente en un directorio llamado `data` dentro de esta misma carpeta.
   - `traffic.mitm`: Tráfico binario puro que puedes importar luego en la UI de mitmproxy.
   - `traffic_log.txt`: Registro en **texto plano** legible con todo el historial de los flujos interceptados.

---

## Explicación Técnica (Por qué cada parte es necesaria)

### 1. `Dockerfile`

- **Base `mitmproxy/mitmproxy`**: Se basa en la imagen oficial segura que ya incluye mitmproxy instalado y todas sus dependencias en Python, montado sobre Debian.
- **Instalación de `adb` y `dos2unix`**: Es vital instalar el paquete `adb` para interactuar con BlueStacks. `dos2unix` es **crítico en Windows**, ya que si editas el `entrypoint.sh` en tu editor de código, se guardará con saltos de línea `CRLF`, los cuales Linux (dentro del contenedor) no entiende y provocan que el contenedor crashee inmediatamente por un error de sintaxis en bash.
- **Contexto de Usuario**: Por seguridad, los comandos de instalación ocurren como `root`, pero la imagen vuelve al usuario `mitmproxy` de bajo privilegio para ejecutar la aplicación de red.

### 2. `docker-compose.yml`

- **Volumen Persistente (`./data:/data`)**: Crucial para que el contenedor pueda depositar el tráfico en tu disco local. Si el contenedor se destruye, no pierdes tus capturas.
- **`extra_hosts` con `host.docker.internal`**: Este es el **puente mágico en Windows**. Dentro de un contenedor Docker, `localhost` (127.0.0.1) se refiere al _interior del contenedor_, no a tu Windows. Usando `host.docker.internal` forzamos a que el contenedor pueda "hablar" hacia afuera y alcanzar tu BlueStacks en el host.

### 3. `entrypoint.sh`

- **Robustez (`|| true`)**: El script está diseñado para no matar el contenedor si falla algo relacionado a ADB. Cuando intentamos conectar ADB, capturamos el output en una variable y manejamos el fallo silenciosamente, permitiendo que el proxy `mitmweb` siga iniciando sin crashear docker.
- **Log unificado**: Usamos `tee -a` para empujar tanto los mensajes del script de inicio, la versión ADB, su respuesta, como el registro en texto plano del tráfico hacia el archivo temporal `/data/traffic_log.txt` que persiste en tu Windows.
- **`--set block_global=false`**: Por seguridad, versiones recientes de mitmproxy por defecto deniegan tráfico si no proviene de localhost. Como está corriendo dentro de Docker, las peticiones que llegan desde el emulador Android tienen una IP distinta (provienen de la red del gateway del docker). Apagar este filtro es fundamental.
- **`--set flow_detail=2`**: Permite que el proxy devuelva todo el tráfico en formato texto plano y las guarde también en tu documento de logs, cumpliendo con tu requerimiento de flujos legibles.

---

## Opcional: Justificación Arquitectónica (1 vs 2 Contenedores)

Requerías saber si era mejor separar ADB y MITM en dos contenedores para que estuvieran comunicados por red interna. Arquitectónicamente, bajo el patrón puro de Microservicios (_Separation of Concerns_), cada contenedor debería correr un solo proceso. Tendríamos un contenedor "mitmproxy", y un contenedor temporal/efímero ("sidecar init") que ejecutaría los comandos de inicialización de ADB contra el host y luego se destruiría (o se desactivaría).

**Por qué no lo apliqué aquí y elegí 1 contenedor:**
Para **desarrollo local y hacking**, la inyección de `adb` es tan liviana (ocupa escasos megabytes) que segregarla no merece la enorme penalización de la complejidad operativa. Si lo separamos:

1. Habría problemas de _condiciones de carrera_ (_race conditions_): el contenedor ADB podría conectarse con BlueStacks antes de que el proxy esté listo para recibir tráfico, reventando la navegación en el emulador en esos milisegundos.
2. Añade un "punto único de fallo" orquestado y un `docker-compose.yml` muy complejo solo para correr un `adb connect` y luego frenar.
3. Se vuelve difícil sincronizar los logs de ambos sistemas.

Hacerlo en un solo contenedor, como se entregó, garantiza inmutabilidad, logs cronológicos secuenciales sin superposición, y una ejecución inmediata y robusta lista para producción local sin dependencias fantasmas de otros microservicios.
