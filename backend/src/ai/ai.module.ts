import { Module } from '@nestjs/common';
import { ApplicationsModule } from '../applications/applications.module';
import { UsersModule } from '../users/users.module';
import { AiController } from './ai.controller';
import { AiService } from './ai.service';

@Module({
  imports: [UsersModule, ApplicationsModule],
  providers: [AiService],
  controllers: [AiController],
})
export class AiModule {}
