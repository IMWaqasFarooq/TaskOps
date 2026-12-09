import { identityFromClaims, Role } from './auth-user.js';

describe('identityFromClaims', () => {
  it('maps Keycloak realm roles and groups', () => {
    const identity = identityFromClaims({
      sub: 'kc-1',
      email: 'bob@taskops.dev',
      name: 'Bob Manager',
      realm_access: { roles: ['manager', 'offline_access', 'default-roles-taskops'] },
      groups: ['engineering'],
    });
    expect(identity).toEqual({
      subject: 'kc-1',
      email: 'bob@taskops.dev',
      name: 'Bob Manager',
      roles: [Role.Manager],
      department: 'engineering',
    });
  });

  it('maps Entra ID app roles case-insensitively', () => {
    const identity = identityFromClaims({ sub: 'entra-1', roles: ['Admin'], preferred_username: 'a@corp.com' });
    expect(identity.roles).toEqual([Role.Admin]);
    expect(identity.email).toBe('a@corp.com');
    expect(identity.department).toBeNull();
  });

  it('ignores unknown roles and non-string values', () => {
    expect(identityFromClaims({ sub: 's', roles: ['superuser', 42, 'member'] }).roles).toEqual([Role.Member]);
  });

  it('rejects a token without a subject', () => {
    expect(() => identityFromClaims({})).toThrow('Token has no subject');
  });
});
