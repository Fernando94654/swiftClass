# Security Activity 11: Secure iOS client (BibliotecaSegura)

iOS client for the Activity 10 API (`https://10.14.255.73`): build it insecure on purpose, attack it, apply the defenses, and repeat the attacks.

- `BibliotecaSegura/`: Xcode project (SwiftUI, MVVM). Same code base as Activity 14 plus a Phase 1 switch.
- `test_api.sh`: server smoke test (section 2.4), adapted to this VM. Output: `test_api_output.txt` (8/8 OK).
- `attack4_expired_token.sh`: Attack 4, runs on the VM.

## Phase switch

The build is secure by default. To build the vulnerable Phase 1 app:

Target BibliotecaSegura > Build Settings > search "Active Compilation Conditions" > add `INSECURE_MODE` to Debug and Release.

The login screen footer shows which build is running (`Phase 1 · INSECURE build` / `Phase 3 · Secure build`). Remove `INSECURE_MODE` to go back to Phase 3.

| File | Phase 1 (`INSECURE_MODE`) | Phase 3 (default) |
|---|---|---|
| Session delegate | `InsecureSessionDelegate` (accepts any certificate) | `PinnedSessionDelegate` (only `Resources/ca.cer`) |
| Token storage | `InsecureTokenStore` (UserDefaults, plain text) | `KeychainTokenStore` (Keychain) |

The insecure files are wrapped in `#if INSECURE_MODE`, so they are not even compiled into the secure build.

## Server baseline (done)

On the VM: `cd ~/certs && ./test_api.sh` gives 8 OK, 0 failed (see `test_api_output.txt`). Take a screenshot of it.

Users: `alumno@tec.mx` / `ClaveSegura123` (rol lector), `admin@tec.mx` / `AdminSegura123` (rol admin; needed to create, edit and delete).

## Lab steps (Mac, campus network or VPN)

1. `git pull`, open `Activity11/BibliotecaSegura/BibliotecaSegura.xcodeproj`, pick an iPhone simulator.
2. Add `INSECURE_MODE` (see above), Cmd+R, log in as `alumno@tec.mx`. Footer must say Phase 1.

### Phase 2: attacks on the insecure build (screenshot each one)

**Attack 1: MITM proxy**
1. `brew install mitmproxy` (or `pip3 install mitmproxy`).
2. `mitmproxy -p 8080 --ssl-insecure` (`--ssl-insecure` because the real server uses your local CA).
3. Mac System Settings > Network > Wi-Fi > Details > Proxies: turn on Web proxy (HTTP) and Secure web proxy (HTTPS), both `127.0.0.1` port `8080`. The simulator uses the Mac's proxy.
4. In the app: log out, log in, open the list.
5. In mitmproxy, open `POST /login` (password in plain text) and `GET /libros` (`Authorization: Bearer ...`). Screenshot.

**Attack 2: steal the token from storage**
```bash
APP_DATA=$(xcrun simctl get_app_container booted com.fernando.BibliotecaSegura data)
plutil -p "$APP_DATA/Library/Preferences/com.fernando.BibliotecaSegura.plist"
```
Shows `"jwt_token" => "eyJ..."`. Screenshot.

**Attack 3: reverse engineering the binary**
```bash
cd Activity11/BibliotecaSegura
xcodebuild -scheme BibliotecaSegura -configuration Release -sdk iphonesimulator -derivedDataPath build \
  SWIFT_ACTIVE_COMPILATION_CONDITIONS='$(inherited) INSECURE_MODE' build
strings build/Build/Products/Release-iphonesimulator/BibliotecaSegura.app/BibliotecaSegura \
  | grep -iE "secret|password|10\.14\.|Insecure"
```
Shows the API URL and the insecure classes; no `JWT_SECRET` (it only lives on the server). Screenshot.

**Attack 4: reuse an expired token** (on the VM)
```bash
ssh admin01@10.14.255.73
cd ~/app-node && ./attack4_expired_token.sh
```
Restarts node-server with `JWT_EXPIRES_IN=10s`, steals a token, gets 200, waits 12 s, gets `401 Token inválido o expirado`, then restores the server with `.env`. Screenshot.

**Attack 5: custom URL scheme hijacking** (conceptual, the app has no OAuth redirect)
If the app declared `bibliotecasegura://callback?token=...` in `CFBundleURLSchemes`, any other app can declare the same scheme and iOS does not guarantee which app receives the link, so a malicious app could get the token.

### Phase 3: secure build
Remove `INSECURE_MODE`. **Delete the app from the simulator** (long press > Remove App) so the old UserDefaults file is gone. Cmd+R; footer must say Phase 3.

### Phase 4: repeat the attacks (screenshot each one)
1. **MITM:** with mitmproxy and the Mac proxy still on, log in. The app shows "The server's certificate could not be verified, so the connection was blocked for your security." Extra proof: `xcrun simctl keychain booted add-root-cert ~/.mitmproxy/mitmproxy-ca-cert.pem` and try again: it still fails, because pinning ignores the system trust store. Turn the Mac proxy off afterwards.
2. **Storage:** run the Attack 2 commands again: no `jwt_token` (the file may not exist at all). The token is in the Keychain.
3. **Binary:** run the Attack 3 build without the `SWIFT_ACTIVE_COMPILATION_CONDITIONS=...` override, then the same `strings`: only the public API URL, no `Insecure` classes, no secrets.
4. **Expired token:** same result, 401 (server-side control). In the app, after 15 min any action shows "Your session expired, please log in again."
5. **URL scheme:** not applicable; the defense is Universal Links (below).

## Universal Links (6.4, conceptual)
Publish `https://<domain>/.well-known/apple-app-site-association` listing the app ID, and add `applinks:<domain>` in Signing & Capabilities > Associated Domains. iOS verifies that the domain owner allows the app before opening the link, so another app cannot claim it. It needs a real DNS name with a publicly trusted certificate, so it does not apply to a bare IP like this VM.

## Reflection table

| Attack | Phase 1 result | Layer that stops it (Phase 3) | Why |
|---|---|---|---|
| 1. MITM proxy | Password and JWT visible in mitmproxy | Certificate pinning (`PinnedSessionDelegate`) | Trust is anchored only to `ca.cer`; the proxy's certificate is not signed by that CA, so the TLS challenge is cancelled even if the proxy CA is installed on the device |
| 2. Read local storage | JWT in plain text in the `.plist` | Keychain (`KeychainTokenStore`) | The token is encrypted by iOS, isolated per app and `ThisDeviceOnly` (not in backups) |
| 3. `strings` on binary | API URL and insecure classes visible | Server-side secrets + conditional compilation | `JWT_SECRET` and DB credentials never ship in the app; the only string is the public API URL |
| 4. Expired token | 401 after expiry | Server: short JWT expiry (`JWT_EXPIRES_IN`) + `verificarToken` | The server verifies `exp` on every request; a stolen token is only useful for a few minutes |
| 5. URL scheme hijack | Possible in theory | Universal Links | iOS verifies domain ownership before handing the link to the app |

## Deliverables checklist
- [ ] Screenshot `test_api.sh` 8/8 OK
- [ ] Screenshots of attacks 1–4 succeeding (Phase 1)
- [ ] Screenshots of attacks 1–4 failing (Phase 4)
- [ ] Code: this folder (or the repo link)
- [ ] Reflection table (above)
