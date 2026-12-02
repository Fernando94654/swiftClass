# Actividad 11: pasos en el laboratorio (Mac desde cero)

## 1. Preparación
1. Conéctate a la red del campus o a la VPN.
2. Abre Terminal (Cmd+Espacio, escribe "Terminal").
3. Ejecuta:
   ```bash
   git clone https://github.com/Fernando94654/swiftClass.git
   cd swiftClass/Activity11
   brew install mitmproxy || pip3 install --user mitmproxy
   ```
   Si `mitmproxy` no se encuentra después de instalarlo con pip: `export PATH="$(python3 -m site --user-base)/bin:$PATH"`

## 2. Evidencia del servidor
```bash
ssh admin01@10.14.255.73
cd ~/certs && ./test_api.sh
```
📸 Captura de 8 OK y 0 fallidas. No cierres esta sesión SSH; la usas en el paso 7.

## 3. Compilar la app insegura (Fase 1)
1. `open BibliotecaSegura/BibliotecaSegura.xcodeproj`
2. Clic en el target BibliotecaSegura, pestaña Build Settings, busca "Active Compilation Conditions". En Debug y en Release agrega `INSECURE_MODE`.
3. Si te pide Signing: Signing & Capabilities > Team > tu Personal Team.
4. Elige un simulador de iPhone y presiona Cmd+R. El pie del login debe decir "Phase 1 · INSECURE build".

## 4. Ataque 1: MITM
1. En una Terminal nueva: `mitmproxy -p 8080 --ssl-insecure`
2. En la Mac ve a Ajustes del Sistema > Red > Wi-Fi > Detalles > Proxies. Activa "Proxy web" y "Proxy web seguro", los dos con `127.0.0.1` y puerto `8080`.
3. En la app, inicia sesión con `alumno@tec.mx` / `ClaveSegura123`.
4. En mitmproxy, selecciona `POST /login` con las flechas y presiona Enter. 📸 Se ve la contraseña.
5. Presiona `q`, abre `GET /libros`. 📸 Se ve el header `Authorization: Bearer`.
6. Deja mitmproxy y el proxy encendidos para la Fase 4.

## 5. Ataque 2: token en almacenamiento
```bash
APP_DATA=$(xcrun simctl get_app_container booted com.fernando.BibliotecaSegura data)
plutil -p "$APP_DATA/Library/Preferences/com.fernando.BibliotecaSegura.plist"
```
📸 Captura de `jwt_token`.

## 6. Ataque 3: strings sobre el binario
```bash
cd ~/swiftClass/Activity11/BibliotecaSegura
xcodebuild -scheme BibliotecaSegura -configuration Release -sdk iphonesimulator -derivedDataPath build SWIFT_ACTIVE_COMPILATION_CONDITIONS='$(inherited) INSECURE_MODE' build | tail -1
strings build/Build/Products/Release-iphonesimulator/BibliotecaSegura.app/BibliotecaSegura | grep -iE "secret|password|10\.14\.|Insecure"
```
📸 Captura de la salida.

## 7. Ataque 4: token expirado (en la sesión SSH del paso 2)
```bash
cd ~/app-node && ./attack4_expired_token.sh
```
📸 Captura del 200 seguido del 401.

## 8. Compilar la app segura (Fase 3)
1. En el simulador, mantén presionado el icono de la app y elige "Eliminar app".
2. En Xcode, quita `INSECURE_MODE` de Debug y de Release, y presiona Cmd+R. El pie debe decir "Phase 3 · Secure build".

## 9. Fase 4: repetir los ataques
1. **MITM:** con el proxy todavía encendido, inicia sesión. 📸 Error de certificado en la app, y mitmproxy no muestra la contraseña.
2. **Prueba extra de MITM:** ejecuta `xcrun simctl keychain booted add-root-cert ~/.mitmproxy/mitmproxy-ca-cert.pem` e inicia sesión otra vez. 📸 Sigue fallando.
3. **Apaga los proxies de la Mac** e inicia sesión. Ahora sí funciona.
4. **Almacenamiento:** repite los comandos del paso 5. 📸 Ya no aparece `jwt_token` (también puede salir un error de que el archivo no existe).
5. **Binario:** repite el paso 6 pero sin `SWIFT_ACTIVE_COMPILATION_CONDITIONS=...` en el comando de xcodebuild, y vuelve a correr `strings`. 📸 Solo aparece la URL, sin "Insecure" ni secretos.
6. **Token expirado:** 📸 repite el paso 7 y obtienes el mismo 401.

## 10. Entrega
- Todas las capturas 📸.
- El link del repo (carpeta `Activity11`).
- La tabla de reflexión, que ya está en `Activity11/README.md`.
