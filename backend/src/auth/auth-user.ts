import type { JWTPayload } from 'jose';

export enum Role {
  Admin = 'admin',
  Manager = 'manager',
  Member = 'member',
}

export interface TokenIdentity {
  subject: string;
  email: string | null;
  name: string | null;
  roles: Role[];
  department: string | null;
}

export interface AuthUser extends TokenIdentity {
  id: string;
}

const KNOWN_ROLES = new Set<string>(Object.values(Role));

// Entra ID: `roles`, Keycloak: `realm_access.roles`
export function identityFromClaims(claims: JWTPayload): TokenIdentity {
  if (!claims.sub) throw new Error('Token has no subject');

  const realmAccess = claims.realm_access as { roles?: unknown } | undefined;
  const rawRoles = [
    ...asStringArray(claims.roles),
    ...asStringArray(realmAccess?.roles),
  ].map((role) => role.toLowerCase());

  const roles = [...new Set(rawRoles)].filter((role): role is Role =>
    KNOWN_ROLES.has(role),
  );

  return {
    subject: claims.sub,
    email: asString(claims.email) ?? asString(claims.preferred_username),
    name: asString(claims.name),
    roles,
    department: asStringArray(claims.groups)[0] ?? null,
  };
}

function asString(value: unknown): string | null {
  return typeof value === 'string' && value.length > 0 ? value : null;
}

function asStringArray(value: unknown): string[] {
  return Array.isArray(value) ? value.filter((v) => typeof v === 'string') : [];
}
