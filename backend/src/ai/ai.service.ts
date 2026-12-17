import { BadRequestException, Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ApplicationsService } from '../applications/applications.service';
import { UsersService } from '../users/users.service';
import { User } from '../users/user.entity';
import { AnalyzeJobDto, CoverLetterDto } from './dto/ai.dto';
import { GeminiProvider } from './gemini.provider';
import { AiProvider, CandidateProfile } from './job-summary';
import { MockProvider } from './mock.provider';

@Injectable()
export class AiService {
  private readonly provider: AiProvider;

  constructor(config: ConfigService, private readonly users: UsersService, private readonly apps: ApplicationsService) {
    const key = config.get<string>('GEMINI_API_KEY');
    this.provider = key
      ? new GeminiProvider(key, config.get<string>('GEMINI_MODEL', 'gemini-2.5-flash'))
      : new MockProvider();
    new Logger('AI').log(`AI provider: ${this.provider.name}`);
  }

  get providerName() {
    return this.provider.name;
  }

  async analyzeJob(userId: string, dto: AnalyzeJobDto) {
    const profile = toProfile(await this.users.findById(userId));
    if (dto.applicationId) await this.apps.findOne(userId, dto.applicationId); // ownership check before spending AI quota
    const summary = await this.provider.summarizeJob(dto.jobText, profile);
    if (dto.applicationId) {
      await this.apps.saveAiResult(userId, dto.applicationId, { aiSummary: summary, jobDescription: dto.jobText }, `AI analysis: ${summary.matchScore}% match`);
    }
    return summary;
  }

  async coverLetter(userId: string, dto: CoverLetterDto) {
    const [user, app] = await Promise.all([this.users.findById(userId), this.apps.findOne(userId, dto.applicationId)]);
    if (!user.skills?.length && !user.summary) {
      throw new BadRequestException('Add your skills or a short summary to your profile first, so the letter is about you.');
    }
    const letter = await this.provider.coverLetter({
      profile: toProfile(user),
      company: app.company,
      role: app.role,
      jobDescription: app.jobDescription,
      tone: dto.tone ?? 'professional',
      language: dto.language ?? 'English',
      maxWords: dto.maxWords ?? 300,
    });
    await this.apps.saveAiResult(userId, app.id, { coverLetter: letter }, 'AI cover letter generated');
    return { coverLetter: letter, provider: this.provider.name };
  }
}

function toProfile(u: User): CandidateProfile {
  return { name: u.name, headline: u.headline, location: u.location, skills: u.skills ?? [], summary: u.summary };
}
