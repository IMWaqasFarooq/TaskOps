# TaskOps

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

## Access rules

| Role | Sees | Can change |
|---|---|---|
| admin | all tasks | everything |
| manager | tasks in their department | any field on tasks in their department; delete them |
| member | tasks assigned to or created by them | only the **status** of tasks assigned to them |

Other rules: assignees must belong to the task's department, a task's department can't change after creation, and an unreadable task returns **404, not 403**, so callers can't probe which ids exist. The rules are pure functions in [`backend/src/tasks/task.policy.ts`](backend/src/tasks/task.policy.ts), unit-tested in isolation.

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

## Tests

```bash
cd backend && npm test
```

The token verifier is tested with real RS256 signatures from a locally generated key pair, including tokens with the wrong audience, the wrong issuer, an expired `exp`, a foreign signing key, and `alg: none`.

## Using Microsoft Entra ID instead of Keycloak

1. Register an API app with an **app ID URI** (for example `api://taskops`) and app roles `admin`, `manager`, `member`.
2. Register a mobile app (public client) with a redirect URI, and grant it a delegated scope on the API.
3. Set `OIDC_ISSUER=https://login.microsoftonline.com/<tenant-id>/v2.0` and `OIDC_AUDIENCE` to the API's client ID or app ID URI.

## Roadmap

- [x] NestJS API: OIDC token verification, JIT provisioning, RBAC + ABAC, cursor pagination, OpenAPI
- [ ] Flutter app: PKCE login, secure token storage, silent refresh, BLoC, offline cache
- [ ] Redis caching and rate limiting
- [ ] Signed, idempotent webhooks
- [ ] LLM assistant with tool calling over the task API
- [ ] Docker image and GitHub Actions CI
