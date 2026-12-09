# TaskOps

[![CI](https://github.com/IMWaqasFarooq/TaskOps/actions/workflows/ci.yml/badge.svg)](https://github.com/IMWaqasFarooq/TaskOps/actions/workflows/ci.yml)

Full-stack enterprise task platform: a **Node.js (NestJS + TypeScript)** API and a **Flutter** mobile app, secured with **OIDC single sign-on** (Keycloak locally, Microsoft Entra ID in production) and role- plus attribute-based access control.

## Architecture

```
Flutter app ──(Authorization Code + PKCE)──▶ Identity provider (Keycloak / Entra ID)
     │                                              │
     │  Bearer access token                         │ JWKS (public signing keys)
     ▼                                              ▼
NestJS API ── verifies signature, issuer, audience, expiry ── RBAC/ABAC ── Prisma ── PostgreSQL
```

- **The API never sees passwords.** It only validates access tokens against the provider's JWKS, found through OIDC discovery.
- **Just-in-time provisioning:** the first authenticated request upserts the user; profile, roles and department come from token claims on every request, so the IdP stays the source of truth.
- **Provider-agnostic claims:** Keycloak realm roles (`realm_access.roles`) and Entra ID app roles (`roles`) both map to `admin | manager | member`; the `groups` claim maps to the department.

### Code structure

Both apps are split by feature, with the same dependency rule inside each feature: outer layers depend on inner ones, and the domain depends on nothing.

**Backend (clean modular):** one Nest module per feature. Features with business rules are layered:

```
backend/src/tasks/
├── domain/           Task entity, access policy, errors, repository ports (no Nest, no Prisma)
├── application/      one use case per action: list, get, create, update, delete
├── infrastructure/   Prisma adapters implementing the ports, row ↔ entity mapping
├── presentation/     controller, DTOs, domain error → HTTP mapping
└── tasks.module.ts   binds ports to adapters
```

`assistant` follows the same layout: the model provider (Ollama or Claude) is an adapter behind an `AssistantModel` port. `auth` (token verification) and `users` (profile sync) are infrastructure concerns and stay as plain modules. Use cases are tested against an in-memory repository, without a database or mocks.

**Mobile (feature-first Clean Architecture):**

```
mobile/lib/
├── core/             config, Failure + Result types, Dio auth interceptor
└── features/
    ├── auth/         domain (repository contract, use cases) · data (AppAuth, secure storage) · presentation (cubit, login page)
    ├── assistant/    domain (chat message, contract, use case) · data (remote data source) · presentation (cubit, chat page, bubbles)
    └── tasks/        domain (entities, contract, use cases) · data (remote + Hive data sources, models) · presentation (cubit, pages, widgets)
```

Errors cross layers as a Dart 3 `sealed class Result` (`Ok` / `Err` with a typed `Failure`), so the cubits handle every case with exhaustive pattern matching.

## Access rules

| Role | Sees | Can change |
|---|---|---|
| admin | all tasks | everything |
| manager | tasks in their department | any field on tasks in their department; delete them |
| member | tasks assigned to or created by them | only the **status** of tasks assigned to them |

Other rules: assignees must belong to the task's department, a task's department can't change after creation, and an unreadable task returns **404, not 403**, so callers can't probe which ids exist. The rules are pure functions in [`backend/src/tasks/task.policy.ts`](backend/src/tasks/domain/task.policy.ts), unit-tested in isolation.

## Run locally

Requires Docker and Node 22+.

```bash
docker compose up -d                      # Postgres + Keycloak (realm auto-imported)
cd backend
cp .env.example .env
npm install
npx prisma migrate dev
npm run start:dev                         # http://localhost:3000
```

Or run the API in a container too:

```bash
docker compose --profile api up -d --build   # Postgres + Keycloak + API, migrations run on start
```

- API docs: http://localhost:3000/docs. Click **Authorize** to sign in through Keycloak (Authorization Code + PKCE).
- Keycloak admin: http://localhost:8080 (admin / admin)

### Test users (password: `password`)

| User | Role | Department |
|---|---|---|
| alice | admin | engineering |
| bob | manager | engineering |
| carol | member | engineering |
| dave | member | operations |

Get a token from the command line (the dev realm enables the password grant for testing only):

```bash
curl -s http://localhost:8080/realms/taskops/protocol/openid-connect/token \
  -d grant_type=password -d client_id=taskops-mobile -d username=bob -d password=password -d scope=openid
```

## Mobile app

```bash
cd mobile
flutter pub get
flutter run                               # iOS simulator: localhost works as-is
```

For an Android emulator, forward the ports first so the app reaches Keycloak and the API on `localhost` (tokens must keep the `localhost` issuer):

```bash
adb reverse tcp:8080 tcp:8080 && adb reverse tcp:3000 tcp:3000
```

Point it at another environment with `--dart-define=API_BASE_URL=... --dart-define=OIDC_ISSUER=...`.

- **Login:** Authorization Code + PKCE through the system browser (`flutter_appauth`); the app never handles passwords.
- **Tokens:** stored in secure storage (iOS Keychain, Android Keystore); refreshed shortly before expiry. Parallel requests share a single refresh, because the IdP rotates refresh tokens and rejects reuse.
- **401 handling:** a Dio interceptor refreshes and retries once; if the refresh token is rejected the user is sent back to sign-in. A network failure during refresh keeps the session.
- **Offline:** the last task list and profile are cached in Hive; when the API is unreachable the app shows cached data read-only.
- **State:** BLoC (Cubits) with optimistic status updates that roll back if the API refuses the change.
- **Assistant:** a chat screen (sparkle icon on the task list) that talks to `POST /assistant`. Failed messages can be retried, and the task list reloads when you leave the chat, so changes the assistant made show up.

## AI assistant and MCP server

Both run the **same four tools** (`list_tasks`, `get_task`, `create_task`, `update_task`), and each tool calls the task use cases as the signed-in user. A model can never see or change more than the user could through the REST API. Tool inputs are validated with zod before anything runs.

- **`POST /assistant`** sends the conversation to the configured model with the tools attached, runs the tool loop server-side and returns the final reply. The provider is picked by `ASSISTANT_PROVIDER`:
  - `ollama` (default, free): a local open model, `qwen2.5:7b` unless `ASSISTANT_MODEL` says otherwise. Run `brew install ollama && ollama pull qwen2.5:7b`.
  - `claude`: the Anthropic API through the TypeScript SDK's tool runner. Set `ANTHROPIC_API_KEY`.

  If the provider is unreachable or misconfigured, the endpoint returns 503.
- **`POST /mcp`** is a stateless Streamable HTTP MCP server behind the same bearer-token guard, so any MCP client can use the tools as the token's user:

```bash
claude mcp add --transport http taskops http://localhost:3000/mcp --header "Authorization: Bearer $TOKEN"
```

Task titles and descriptions are user-written, so the system prompt tells the model to treat them as data. The real boundary is that tools run with the user's own permissions.

## Tests

```bash
(cd backend && npm test)    # 56 tests
(cd mobile && flutter test)  # 41 tests
```

The token verifier is tested with real RS256 signatures from a locally generated key pair, including tokens with the wrong audience, the wrong issuer, an expired `exp`, a foreign signing key, and `alg: none`.

## Security

Rate limits per user, Helmet headers with a strict CSP, a closed-by-default CORS policy, request size limits, dependency auditing in CI and least-privilege AI tools. See [SECURITY.md](SECURITY.md) for how each OWASP API, Mobile and LLM Top 10 risk is handled, and the known gaps.

## Using Microsoft Entra ID instead of Keycloak

1. Register an API app with an **app ID URI** (for example `api://taskops`) and app roles `admin`, `manager`, `member`.
2. Register a mobile app (public client) with a redirect URI, and grant it a delegated scope on the API.
3. Set `OIDC_ISSUER=https://login.microsoftonline.com/<tenant-id>/v2.0` and `OIDC_AUDIENCE` to the API's client ID or app ID URI.

## Roadmap

- [x] NestJS API: OIDC token verification, JIT provisioning, RBAC + ABAC, cursor pagination, OpenAPI
- [x] Flutter app: PKCE login, secure token storage, silent refresh, BLoC, offline cache
- [x] Docker image and GitHub Actions CI (type-check, tests, migrations against Postgres, Flutter analyze/test, image build)
- [x] AI assistant with tool calling (local Ollama or Claude), and an MCP server exposing the same tools
- [x] Assistant chat screen in the Flutter app
- [x] Security hardening mapped to OWASP (rate limiting, headers, CORS, audit in CI)
- [ ] Redis caching and shared rate-limit store
- [ ] Signed, idempotent webhooks
