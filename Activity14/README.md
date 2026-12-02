# Activity 14: Secure CRUD (SwiftUI + API on the VM)

- `Biblioteca/`: iOS app (SwiftUI, MVVM). Login + CRUD of books against `https://10.14.255.73`.
- `api/`: Node/Express API running dockerized on the VM (`app.js`, `Dockerfile`, `.env.example`, `test_api.sh`).

## API (on the VM, `~/app-node`)

| Method | Route | Protection |
|---|---|---|
| POST | /login | public, returns `{ token, tipo, expira_en }` |
| GET | /libros | `verificarToken` |
| POST | /libros | `verificarToken` + `soloRol('admin')` |
| PUT | /libros/:id | `verificarToken` + `soloRol('admin')` |
| DELETE | /libros/:id | `verificarToken` + `soloRol('admin')` |

All queries are parameterized (`$1, $2...`). `:id` is validated as a positive integer, title and author are required (max 100 chars).

Redeploy after changing `app.js`:

```bash
cd ~/app-node
docker build -t node-app .
docker rm -f node-server
docker run -d --name node-server --network app-network --env-file .env node-app
docker restart nginx-proxy
```

Smoke test from any machine on the campus network or VPN:

```bash
EMAIL=admin@tec.mx PASSWORD='...' ./api/test_api.sh
```

## App structure

- `Model/`: `Libro`, `LibroInput`, login request/response.
- `Networking/`: `APIClient` (one generic `send`), `PinnedSessionDelegate` (certificate pinning to `Resources/ca.cer`), `AppError` (descriptive messages).
- `Storage/TokenStore`: JWT in the Keychain, never in UserDefaults.
- `Services/`: `AuthService`, `APILibroService` (real) and `InMemoryLibroService` (Part 1 / previews).
- `ViewModel/`: `SessionViewModel` (login/logout), `LibrosViewModel` (CRUD + validation).
- `Views/`: no networking or data code.