// Origin and response-header policy for the AI proxy.
//
// Kept separate from index.js so the security-relevant rules stay reviewable as
// one unit. This server intentionally sets no `Set-Cookie`
// header: the Anthropic API key stays in `process.env` and never reaches a
// response, so there is nothing for HttpOnly/Secure/SameSite to protect here.
// Adding a session cookie later means adding those attributes at the same time.

/**
 * Origins trusted when `ALLOWED_ORIGINS` is unset. These cover the usual local
 * dev servers, so a desktop or `--web-port 5173` web session needs no
 * configuration. Native Flutter clients send no Origin and never consult this.
 */
export const DEFAULT_DEV_ORIGINS = [
  'http://localhost:8787',
  'http://127.0.0.1:8787',
  'http://localhost:5173',
  'http://127.0.0.1:5173',
  'http://localhost:3000',
  'http://127.0.0.1:3000',
  'http://localhost:8080',
  'http://127.0.0.1:8080',
  'http://localhost:4200',
  'http://127.0.0.1:4200',
];

/**
 * Normalise one configured origin to `scheme://host[:port]`.
 *
 * Returns null for anything unusable. A literal `*` is rejected on purpose:
 * the whole point of this module is that the wildcard is not expressible.
 */
export function normalizeOrigin(value) {
  const raw = String(value ?? '').trim().replace(/\/+$/, '');
  if (!raw || raw === '*') return null;
  let url;
  try {
    // Accept bare hosts (`localhost:8787`) from env files that omit the scheme.
    url = new URL(/^[a-z][a-z0-9+.-]*:\/\//i.test(raw) ? raw : `http://${raw}`);
  } catch {
    return null;
  }
  return url.protocol === 'http:' || url.protocol === 'https:' ? url.origin : null;
}

/**
 * Build the trusted-origin set from `ALLOWED_ORIGINS` (comma separated).
 *
 * Unset behaves differently per environment: dev falls back to the local
 * origins, production refuses to start rather than silently trusting a wildcard.
 */
export function buildAllowedOrigins(env = process.env) {
  const configured = String(env.ALLOWED_ORIGINS ?? '').trim();
  const production = env.NODE_ENV === 'production';
  if (!configured && production) {
    throw new Error(
      'ALLOWED_ORIGINS must be set when NODE_ENV=production (comma-separated https:// list)',
    );
  }
  const sources = configured ? configured.split(',') : DEFAULT_DEV_ORIGINS;
  return new Set(sources.map(normalizeOrigin).filter(Boolean));
}

/**
 * The caller's browser origin, or null when the caller is not a browser.
 *
 * `dart:io` HTTP clients (the Flutter desktop/android builds) send no Origin
 * header, so returning null there keeps those builds working: with no Origin
 * the same-origin policy does not apply and no CORS headers are needed.
 * `Origin: null` comes from file:// and sandboxed frames and is treated as
 * untrusted rather than as a missing header.
 */
export function requestOrigin(req) {
  const raw = req?.headers?.origin;
  if (typeof raw !== 'string') return null;
  const trimmed = raw.trim();
  if (!trimmed || trimmed === 'null') return null;
  return normalizeOrigin(trimmed);
}

/**
 * CORS + baseline security headers for one request.
 *
 * `Vary: Origin` is emitted whenever the response shape depends on the request
 * Origin, which is required for correctness if a CDN ever caches these replies.
 * A trusted caller gets its exact origin back (never `*`); an untrusted browser
 * gets no CORS headers, so the browser blocks it while non-browser clients are
 * unaffected.
 */
export function securityHeaders(req, allowedOrigins) {
  const base = {
    'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'no-referrer',
    'Cache-Control': 'no-store',
    // Every response is JSON; nothing here may execute.
    'Content-Security-Policy': "default-src 'none'; frame-ancestors 'none'",
  };
  const origin = requestOrigin(req);
  if (!origin) {
    // Still vary on Origin: the same URL now answers browsers differently.
    return { ...base, Vary: 'Origin' };
  }
  if (!allowedOrigins.has(origin)) {
    return { ...base, Vary: 'Origin' };
  }
  return {
    ...base,
    Vary: 'Origin',
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Headers': 'Content-Type',
    'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
    'Access-Control-Max-Age': '600',
  };
}
