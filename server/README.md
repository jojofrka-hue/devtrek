# Coding Quest AI proxy

The Flutter app never contains an API key. It calls this small Node server, and
the server is the only place that talks to Anthropic.

## Run

```bash
cd server
export ANTHROPIC_API_KEY=sk-ant-...     # PowerShell: $env:ANTHROPIC_API_KEY="..."
node index.js
```

No dependencies are needed (Node 18+ has `fetch`). The server listens on
`http://localhost:8787`.

## Endpoints

- `GET /health` → `{ ok, configured, model }`
- `POST /explain`

```json
{
  "language": "ar",
  "question": "What does this print?",
  "userAnswer": "3",
  "correctAnswer": "4",
  "code": "int x = 2; cout << x + 2;"
}
```

Response: `{ "explanation": "..." }`.

## Security

### Cross-origin policy (CWE-942)

`Access-Control-Allow-Origin` is never `*`. `security.js` builds a set of
trusted origins and echoes back **only** an exact match:

| Client | `Origin` header | Result |
| --- | --- | --- |
| Flutter desktop / Android / iOS | absent (`dart:io` sends none) | Works — no CORS applies |
| Flutter web on a dev port | allowlisted | Works |
| Any other website | not allowlisted | No CORS headers → the browser blocks it |

Configure it with `ALLOWED_ORIGINS` (comma separated). Unset, the server trusts
`DEFAULT_DEV_ORIGINS` in `security.js` so a fresh clone needs no setup. With
`NODE_ENV=production` and no `ALLOWED_ORIGINS`, the server **refuses to start**
rather than falling back to defaults.

Every response also carries `Vary: Origin` (the reply depends on that header, so
a shared cache must not reuse it across origins), plus
`X-Content-Type-Options: nosniff`, `Cache-Control: no-store`, `Referrer-Policy`
and a `default-src 'none'` CSP.

### Cookies and token exposure

This proxy sets **no cookies** — verified against a running server, responses
contain no `Set-Cookie` header. Consequently there is no application cookie to
protect with `HttpOnly` / `Secure` / `SameSite`; if session auth is added later,
those attributes must be added in the same change.

`ANTHROPIC_API_KEY` is read from the environment, used only in the outbound
`x-api-key` header to Anthropic, and never appears in a response body or header.
Error replies are limited to a fixed set of slugs (`CLIENT_SAFE_ERRORS` in
`index.js`); an unexpected exception surfaces as `request-failed` so internal
detail cannot leak. A `_octo` cookie seen in browser dev tools belongs to
github.com's own responses, not to this server.

### Other limits

- 16 KB request body cap, rejected as `payload-too-large`.
- Per-IP rate limit of 20 requests/minute.

## Notes

- In the Flutter app open **Settings → AI server URL** and set the address the
  app can reach:
  - Android emulator: `http://10.0.2.2:8787`
  - iOS simulator / desktop / web: `http://localhost:8787`
  - Physical phone: `http://<your-computer-LAN-IP>:8787` (same Wi-Fi network)
- `flutter run -d chrome` serves the web build from a **random** localhost port.
  That port is the request's `Origin`, so add it to `ALLOWED_ORIGINS` (or start
  with `--web-port 5173`, which is pre-trusted) when testing on web. Native
  builds need nothing.
- Keep `ANTHROPIC_API_KEY` out of source control. `.env.example` shows the
  expected variable names; this server reads the environment directly.
