import { ForbiddenException, UnauthorizedException, type ExecutionContext } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Role } from './auth-user.js';
import { AuthGuard, bearerToken } from './auth.guard.js';
import { IS_PUBLIC, REQUIRED_ROLES } from './decorators.js';
import type { TokenVerifier } from './token-verifier.js';
import type { UsersService } from '../users/users.service.js';

function contextWith(headers: Record<string, string>) {
  const request: { headers: Record<string, string>; user?: unknown } = { headers };
  const context = {
    getHandler: () => function handler() {},
    getClass: () => class Controller {},
    switchToHttp: () => ({ getRequest: () => request }),
  } as unknown as ExecutionContext;
  return { context, request };
}

function guardWith(metadata: Record<string, unknown>, roles: string[] = ['member']) {
  const reflector = { getAllAndOverride: (key: string) => metadata[key] } as unknown as Reflector;
  const verifier = { verify: vi.fn().mockResolvedValue({ sub: 'u1', realm_access: { roles } }) };
  const users = { provision: vi.fn(async (identity: object) => ({ ...identity, id: 'db-1' })) };
  const guard = new AuthGuard(reflector, verifier as unknown as TokenVerifier, users as unknown as UsersService);
  return { guard, verifier, users };
}

describe('AuthGuard', () => {
  it('lets public routes through without a token', async () => {
    const { guard, verifier } = guardWith({ [IS_PUBLIC]: true });
    await expect(guard.canActivate(contextWith({}).context)).resolves.toBe(true);
    expect(verifier.verify).not.toHaveBeenCalled();
  });

  it('rejects requests without a bearer token', async () => {
    const { guard } = guardWith({});
    await expect(guard.canActivate(contextWith({}).context)).rejects.toBeInstanceOf(UnauthorizedException);
  });

  it('attaches the provisioned user to the request', async () => {
    const { guard } = guardWith({});
    const { context, request } = contextWith({ authorization: 'Bearer abc' });
    await expect(guard.canActivate(context)).resolves.toBe(true);
    expect(request.user).toMatchObject({ id: 'db-1', subject: 'u1', roles: [Role.Member] });
  });

  it('enforces @Roles', async () => {
    const { guard } = guardWith({ [REQUIRED_ROLES]: [Role.Admin, Role.Manager] }, ['member']);
    const { context } = contextWith({ authorization: 'Bearer abc' });
    await expect(guard.canActivate(context)).rejects.toBeInstanceOf(ForbiddenException);
  });
});

describe('bearerToken', () => {
  it.each([
    ['Bearer abc', 'abc'],
    ['bearer abc', 'abc'],
    ['Basic abc', null],
    ['Bearer', null],
    [undefined, null],
  ])('parses %s', (header, expected) => expect(bearerToken(header)).toBe(expected));
});
