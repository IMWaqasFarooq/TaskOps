# Security

How TaskOps addresses the [OWASP API Security Top 10 (2023)](https://owasp.org/API-Security/editions/2023/en/0x11-t10/), the [OWASP Mobile Top 10 (2024)](https://owasp.org/www-project-mobile-top-10/) and the LLM-specific risks of the assistant, plus the gaps that are known and not yet closed.

## Reporting a vulnerability

Please use GitHub's **private vulnerability reporting** (Security tab → "Report a vulnerability") rather than a public issue.

## API (NestJS)

| Risk | How it is handled |
|---|---|
| **API1 Broken object level authorization** | Every task read and write goes through pure policy functions (`tasks/domain/task.policy.ts`). List queries are scoped in the database query itself, not filtered afterwards. A task the caller can't read returns **404, not 403**, so ids can't be probed. |
| **API2 Broken authentication** | The API never handles passwords. Access tokens are verified against the IdP's JWKS (found via OIDC discovery): signature, `iss`, `aud`, `exp`, with an `RS256`/`ES256` allowlist, so `alg: none` and HMAC confusion are rejected. Tests cover wrong audience, wrong issuer, expired tokens, foreign keys and `alg: none`. |
| **API3 Broken object property level authorization** | Global `ValidationPipe` with `whitelist` and `forbidNonWhitelisted`, so unknown fields are rejected (no mass assignment). Members may change only `status`; a task's department can't change after creation. |
| **API4 Unrestricted resource consumption** | Rate limits per user (per IP when anonymous): 120 requests/min overall, 60/min on `/mcp`, 10/min on `/assistant`. JSON bodies are capped at 100 KB, pages at 100 items, conversations at 30 messages of 4,000 characters, and the assistant at 8 tool rounds per message. |
| **API5 Broken function level authorization** | Role checks (`@Roles`) on admin and manager endpoints, enforced by a global guard; every route requires a valid token unless marked `@Public()` (only `/health`). |
| **API6 Unrestricted access to sensitive business flows** | The assistant, the one flow that costs money per call, has the tightest rate limit. Destructive actions (delete) are not exposed to the model at all. |
| **API7 Server side request forgery** | The API never fetches a URL supplied by a caller. The IdP and Ollama URLs come from server configuration only. |
| **API8 Security misconfiguration** | Helmet security headers with a `default-src 'none'` CSP on API responses, HSTS and no `X-Powered-By`. CORS is closed by default and opened only for origins listed in `CORS_ORIGINS`. Swagger is off when `NODE_ENV=production` unless `API_DOCS=true`. The Docker image runs as a non-root user. Unexpected errors return a generic 500 without internals. |
| **API9 Improper inventory management** | Every REST route is documented in OpenAPI (`/docs`); the MCP endpoint and its tools are documented in the README. |
| **API10 Unsafe consumption of APIs** | Model output is treated as untrusted input: every tool call is validated against a zod schema before it runs. Responses from the IdP are trusted only after signature verification. |

## AI assistant and MCP

Mapped to the [OWASP Top 10 for LLM Applications](https://genai.owasp.org/llm-top-10/):

- **Prompt injection (LLM01):** task titles and descriptions are user-written and reach the model. The system prompt tells the model to treat them as data, but the real control is that **tools run with the signed-in user's own permissions**, through the same use cases and policy as the REST API. An injected instruction can never do more than the user could do by hand.
- **Excessive agency (LLM06):** four tools only (list, get, create, update), no delete, no free-form queries, no access to other users' data beyond what the policy allows.
- **Sensitive information disclosure (LLM02):** unexpected tool errors reach the model as "The tool failed unexpectedly"; the details go to the server log only.
- **Unbounded consumption (LLM10):** the rate limits, message caps and tool-round limit above, plus `max_tokens` on every Claude request.
- **MCP:** `/mcp` sits behind the same bearer-token guard and rate limiter as the REST API, and is stateless, so there is no session to hijack.

## Mobile (Flutter)

| Risk | How it is handled |
|---|---|
| **M1 Improper credential usage** | No secrets in the app. It is a public OIDC client using Authorization Code + PKCE. |
| **M2 Inadequate supply chain security** | Lockfiles committed for both apps; CI fails on high-severity `npm audit` findings. |
| **M3 Insecure authentication/authorization** | Login happens in the system browser through AppAuth, so the app never sees passwords. Refresh tokens rotate, and parallel requests share one refresh so a rotated token is never replayed. All authorization is enforced server-side. |
| **M4 Insufficient input/output validation** | The server validates everything; client checks exist only for user feedback. Assistant replies are shown as plain text, never rendered as HTML or Markdown. |
| **M5 Insecure communication** | Cleartext HTTP is allowed only in debug builds (Android debug manifest, `allowInsecureConnections` off in release). Release builds require HTTPS. |
| **M6 Inadequate privacy controls** | The app stores only the user's profile and task list, and clears both on sign-out. |
| **M8 Security misconfiguration** | Android backups are disabled, so cached data can't be pulled from a device backup. |
| **M9 Insecure data storage** | Tokens are stored in the iOS Keychain / Android Keystore via `flutter_secure_storage`. |
| **M10 Insufficient cryptography** | No custom cryptography; the platform keystores and TLS do the work. |

## Known gaps

- **Hive cache is not encrypted.** The offline task cache is plain on disk (tokens are not). Fix: an AES cipher for the Hive box, with the key kept in secure storage.
- **No certificate pinning** in the mobile app.
- **No binary hardening (M7).** Release builds should use `flutter build --obfuscate --split-debug-info=...`.
- **Rate limits are in memory,** so they apply per API instance. With several instances they need a shared store such as Redis.
- **No audit log** of who changed which task.
