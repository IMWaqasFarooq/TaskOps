import { McpServer } from '@modelcontextprotocol/sdk/server/mcp.js';
import { StreamableHTTPServerTransport } from '@modelcontextprotocol/sdk/server/streamableHttp.js';
import { Controller, Delete, Get, HttpCode, MethodNotAllowedException, Post, Req, Res } from '@nestjs/common';
import { ApiExcludeController } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import type { Request, Response } from 'express';
import type { AuthUser } from '../../auth/auth-user.js';
import { CurrentUser } from '../../auth/decorators.js';
import { TaskToolbox } from '../application/task-toolbox.js';

@ApiExcludeController()
@Controller('mcp')
@Throttle({ default: { limit: 60, ttl: 60_000 } })
export class McpController {
  constructor(private readonly toolbox: TaskToolbox) {}

  @Post()
  async handle(@CurrentUser() user: AuthUser, @Req() req: Request, @Res() res: Response): Promise<void> {
    const server = new McpServer({ name: 'taskops', version: '1.0.0' });
    for (const tool of this.toolbox.forActor(user)) {
      server.registerTool(
        tool.name,
        { description: tool.description, inputSchema: tool.inputSchema },
        async (input) => {
          try {
            return {
              content: [{ type: 'text', text: await tool.execute(input) }],
            };
          } catch (error) {
            const message = error instanceof Error ? error.message : 'The tool failed';
            return {
              content: [{ type: 'text', text: message }],
              isError: true,
            };
          }
        },
      );
    }

    const transport = new StreamableHTTPServerTransport({
      sessionIdGenerator: undefined,
    });
    res.on('close', () => {
      void transport.close();
      void server.close();
    });
    await server.connect(transport);
    await transport.handleRequest(req, res, req.body);
  }

  @Get()
  @HttpCode(405)
  getNotAllowed(): never {
    throw new MethodNotAllowedException('This MCP server is stateless, use POST');
  }

  @Delete()
  @HttpCode(405)
  deleteNotAllowed(): never {
    throw new MethodNotAllowedException('This MCP server is stateless, use POST');
  }
}
