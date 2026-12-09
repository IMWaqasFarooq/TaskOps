import { ApiProperty } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsIn,
  IsString,
  MaxLength,
  MinLength,
  ValidateNested,
} from 'class-validator';

export class ChatTurnDto {
  @ApiProperty({ enum: ['user', 'assistant'] })
  @IsIn(['user', 'assistant'])
  role: 'user' | 'assistant';

  @ApiProperty({ example: 'What is assigned to me?' })
  @IsString()
  @MinLength(1)
  @MaxLength(4000)
  content: string;
}

export class AskAssistantDto {
  @ApiProperty({
    type: [ChatTurnDto],
    description: 'Conversation so far, ending with the user message',
  })
  @ValidateNested({ each: true })
  @Type(() => ChatTurnDto)
  @ArrayMinSize(1)
  @ArrayMaxSize(30)
  messages: ChatTurnDto[];
}

export class AssistantReplyDto {
  @ApiProperty()
  reply: string;
}
