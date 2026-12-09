import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { AuthUser, TokenIdentity } from '../auth/auth-user.js';

@Injectable()
export class UsersService {
  constructor(private readonly prisma: PrismaService) {}

  async provision(identity: TokenIdentity): Promise<AuthUser> {
    const profile = { email: identity.email, name: identity.name, department: identity.department };
    const user = await this.prisma.user.upsert({
      where: { subject: identity.subject },
      create: { subject: identity.subject, ...profile },
      update: profile,
    });
    return { ...identity, id: user.id };
  }

  findAll(department?: string) {
    return this.prisma.user.findMany({
      where: department ? { department } : undefined,
      select: { id: true, email: true, name: true, department: true },
      orderBy: { name: 'asc' },
    });
  }
}
