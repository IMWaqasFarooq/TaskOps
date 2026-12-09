import { Controller, Get } from '@nestjs/common';
import { ApiBearerAuth, ApiOAuth2, ApiTags } from '@nestjs/swagger';
import { Role, type AuthUser } from '../auth/auth-user.js';
import { CurrentUser, Roles } from '../auth/decorators.js';
import { UsersService } from './users.service.js';

@ApiTags('users')
@ApiBearerAuth()
@ApiOAuth2(['openid'])
@Controller()
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get('me')
  me(@CurrentUser() user: AuthUser) {
    return user;
  }

  @Get('users')
  @Roles(Role.Admin, Role.Manager)
  list(@CurrentUser() user: AuthUser) {
    return this.users.findAll(user.roles.includes(Role.Admin) ? undefined : (user.department ?? '__none__'));
  }
}
