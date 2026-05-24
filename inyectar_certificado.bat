@echo off
chcp 65001 >nul
echo ===================================================
echo   Descargando Certificado MITM en BlueStacks
echo ===================================================
echo.
echo [1/3] Reconectando ADB al emulador...
docker exec mitmproxy_adb adb connect host.docker.internal:5555

echo.
echo [2/3] Empujando certificado nuevo a la carpeta Descargas...
docker exec mitmproxy_adb sh -c "adb -s host.docker.internal:5555 push /home/mitmproxy/.mitmproxy/mitmproxy-ca-cert.pem /sdcard/Download/mitmproxy.cer"

echo.
echo [3/3] Abriendo pantalla de instalacion automaticamente...
docker exec mitmproxy_adb adb -s host.docker.internal:5555 shell am start -a android.settings.SECURITY_SETTINGS
docker exec mitmproxy_adb adb -s host.docker.internal:5555 shell am start -a android.credentials.INSTALL

echo.
echo ===================================================
echo  ✅ ¡LISTO! Certificado copiado al emulador.
echo.
echo  MIRA TU BLUESTACKS! He abierto la pantalla de instalacion.
echo  SI TE PREGUNTA QUE TIPO DE CERTIFICADO ES, ELIGE:
echo  - "Certificado CA" o "Certificado de CA"
echo  - Puede advertirte sobre privacidad, dale a Instalar de todos modos.
echo  - Busca en la carpeta "Descargas" y selecciona "mitmproxy.cer".
echo.
echo  Una vez instalado, el internet en BlueStacks volvera a funcionar para las apps.
echo ===================================================
pause
