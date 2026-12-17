import { Body, Controller, Get, HttpCode, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { AuthUser, CurrentUser } from '../common/current-user.decorator';
import { AiService } from './ai.service';
import { AnalyzeJobDto, CoverLetterDto } from './dto/ai.dto';

@ApiTags('ai')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Throttle({ default: { limit: 10, ttl: 60_000 } }) // protects the AI quota
@Controller('ai')
export class AiController {
  constructor(private readonly ai: AiService) {}

  @Get('status')
  status() {
    return { provider: this.ai.providerName };
  }

  @Post('analyze-job')
  @HttpCode(200)
  analyze(@CurrentUser() user: AuthUser, @Body() dto: AnalyzeJobDto) {
    return this.ai.analyzeJob(user.id, dto);
  }

  @Post('cover-letter')
  @HttpCode(200)
  coverLetter(@CurrentUser() user: AuthUser, @Body() dto: CoverLetterDto) {
    return this.ai.coverLetter(user.id, dto);
  }
}
