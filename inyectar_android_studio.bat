@echo off
chcp 65001 >nul
echo ===================================================
echo   Instalando Certificado MITM en Android Studio (Root)
echo ===================================================
echo.
echo [1/3] Reconectando ADB al emulador de Android Studio...
docker exec mitmproxy_adb adb connect host.docker.internal:5555
adb root >nul 2>&1
timeout /t 2 >nul

echo.
echo [2/3] Creando capa temporal (tmpfs) en /system...
:: En API 30+ el sistema es Read-Only. Usamos un overlay en RAM temporalmente
adb shell "mkdir -m 700 /data/local/tmp/tmp_certs && cp -f /system/etc/security/cacerts/* /data/local/tmp/tmp_certs/ && mount -t tmpfs tmpfs /system/etc/security/cacerts && cp -f /data/local/tmp/tmp_certs/* /system/etc/security/cacerts/" >nul 2>&1

echo.
echo [3/3] Inyectando certificado a la capa del sistema...
powershell -Command "docker exec mitmproxy_adb cat /home/mitmproxy/.mitmproxy/mitmproxy-ca-cert.pem > c8750f0d.0; adb push c8750f0d.0 /data/local/tmp/tmp_certs/c8750f0d.0" >nul 2>&1
adb shell "chmod 644 /data/local/tmp/tmp_certs/c8750f0d.0 && chown root:root /data/local/tmp/tmp_certs/c8750f0d.0 && chcon u:object_r:system_file:s0 /data/local/tmp/tmp_certs/c8750f0d.0 && cp /data/local/tmp/tmp_certs/c8750f0d.0 /system/etc/security/cacerts/" >nul 2>&1

echo.
echo ===================================================
echo  ✅ Proceso de inyeccion finalizado.
echo  IMPORTANTE: Como Android bloquea la particion de
echo  sistema, este certificado se inyecto en RAM. 
echo  Si reinicias o apagas el emulador, vuelve 
echo  a ejecutar este archivo.
echo ===================================================
pause
