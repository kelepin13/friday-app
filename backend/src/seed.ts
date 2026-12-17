/**
 * Creates a demo account with sample applications, for screenshots and demo videos.
 *   npm run seed            → demo@jobhunt.dev / demo-password
 */
import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import { getRepositoryToken } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { AppModule } from './app.module';
import { AuthService } from './auth/auth.service';
import { UsersService } from './users/users.service';
import { ApplicationsService } from './applications/applications.service';
import { Application } from './applications/application.entity';
import { addDays, today } from './common/dates';

const EMAIL = 'demo@jobhunt.dev';
const PASSWORD = 'demo-password';

async function main() {
  const app = await NestFactory.createApplicationContext(AppModule, { logger: ['error', 'warn'] });
  const users = app.get(UsersService);
  const apps = app.get(ApplicationsService);

  const existing = await users.findByEmailWithPassword(EMAIL);
  const userId = existing ? existing.id : (await app.get(AuthService).register({ email: EMAIL, password: PASSWORD, name: 'Demo User' })).user.id;
  if (existing) {
    await app.get<Repository<Application>>(getRepositoryToken(Application)).delete({ userId });
  }
  await users.updateProfile(userId, {
    headline: 'Full-Stack Developer (NestJS, Flutter, Angular)',
    location: 'Jakarta, Indonesia',
    skills: ['TypeScript', 'Node.js', 'NestJS', 'PostgreSQL', 'Redis', 'Flutter', 'Angular', 'React', 'Docker', 'Git'],
    summary: 'Backend-focused full-stack developer building an aircraft-maintenance platform synced with SAP, with job queues, payments and real-time features.',
  });

  const t = today();
  const samples: Parameters<ApplicationsService['create']>[1][] = [
    { company: 'Nordwave', role: 'Backend Developer (Node.js)', location: 'Amsterdam', country: 'Netherlands', source: 'LinkedIn', status: 'interview', appliedAt: addDays(t, -16), salary: '€55k – €65k' },
    { company: 'Vistula Soft', role: 'Full-Stack Engineer', location: 'Kraków', country: 'Poland', source: 'Company site', status: 'screening', appliedAt: addDays(t, -10) },
    { company: 'Lisbon Labs', role: 'Flutter Developer', location: 'Lisbon', country: 'Portugal', source: 'Referral', status: 'applied', appliedAt: addDays(t, -9) },
    { company: 'Rheinwerk Digital', role: 'TypeScript Developer', location: 'Cologne', country: 'Germany', source: 'Arbeitsagentur', status: 'rejected', appliedAt: addDays(t, -30) },
    { company: 'Delta Mobility', role: 'Mobile Engineer', location: 'Rotterdam', country: 'Netherlands', source: 'LinkedIn', status: 'applied', appliedAt: addDays(t, -3) },
    { company: 'Porto Cloud', role: 'Node.js Engineer', location: 'Porto', country: 'Portugal', source: 'LinkedIn', status: 'ghosted', appliedAt: addDays(t, -40) },
    { company: 'Warsaw Fintech', role: 'Backend Engineer (NestJS)', location: 'Warsaw', country: 'Poland', source: 'Just Join IT', status: 'wishlist' },
    { company: 'Utrecht Health', role: 'Full-Stack Developer', location: 'Utrecht', country: 'Netherlands', source: 'Indeed', status: 'offer', appliedAt: addDays(t, -25), salary: '€58k' },
  ];
  for (const s of samples) await apps.create(userId, s);

  console.log(`Seeded ${samples.length} applications for ${EMAIL} / ${PASSWORD}`);
  await app.close();
}

main().catch((e) => { console.error(e); process.exit(1); });
