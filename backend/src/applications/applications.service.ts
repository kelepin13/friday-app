import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Brackets, Repository } from 'typeorm';
import { addDays, daysBetween, today } from '../common/dates';
import { ApplicationEvent, EventType } from './application-event.entity';
import { Application } from './application.entity';
import {
  ACTIVE_STATUSES, APPLICATION_STATUSES, ApplicationStatus, FOLLOW_UP_AFTER_DAYS, RESPONDED_STATUSES, STALE_AFTER_DAYS,
} from './application-status';
import { ChangeStatusDto, CreateApplicationDto, ListApplicationsQuery, UpdateApplicationDto } from './dto/application.dto';

export interface ApplicationStats {
  total: number;
  byStatus: Record<ApplicationStatus, number>;
  active: number;
  /** Share of sent applications that got any answer, 0–100. */
  responseRate: number;
  /** Share of sent applications that reached an interview or offer, 0–100. */
  interviewRate: number;
  followUpsDue: Pick<Application, 'id' | 'company' | 'role' | 'status' | 'followUpAt'>[];
  /** Active applications with no update for STALE_AFTER_DAYS days: candidates for "ghosted". */
  stale: (Pick<Application, 'id' | 'company' | 'role' | 'status'> & { daysSinceUpdate: number })[];
  byCountry: { country: string; count: number }[];
  appliedPerWeek: { week: string; count: number }[];
}

@Injectable()
export class ApplicationsService {
  constructor(
    @InjectRepository(Application) private readonly apps: Repository<Application>,
    @InjectRepository(ApplicationEvent) private readonly events: Repository<ApplicationEvent>,
  ) {}

  async create(userId: string, dto: CreateApplicationDto): Promise<Application> {
    const status = dto.status ?? 'wishlist';
    const app = this.apps.create({ ...dto, userId, status });
    this.applyStatusDefaults(app, status);
    const saved = await this.apps.save(app);
    await this.log(saved.id, 'created', { toStatus: status, message: `Added ${saved.role} at ${saved.company}` });
    return this.findOne(userId, saved.id);
  }

  async list(userId: string, query: ListApplicationsQuery): Promise<Application[]> {
    const qb = this.apps.createQueryBuilder('a').where('a.userId = :userId', { userId });

    if (query.status) {
      const statuses = query.status.split(',').map((s) => s.trim()).filter(Boolean);
      const invalid = statuses.filter((s) => !(APPLICATION_STATUSES as readonly string[]).includes(s));
      if (invalid.length) throw new BadRequestException(`Unknown status: ${invalid.join(', ')}`);
      qb.andWhere('a.status IN (:...statuses)', { statuses });
    }
    if (query.q?.trim()) {
      const q = `%${query.q.trim().toLowerCase()}%`;
      qb.andWhere(new Brackets((w) => {
        for (const col of ['company', 'role', 'location', 'country']) w.orWhere(`LOWER(a.${col}) LIKE :q`, { q });
      }));
    }
    switch (query.sort) {
      case 'created': qb.orderBy('a.createdAt', 'DESC'); break;
      case 'company': qb.orderBy('LOWER(a.company)', 'ASC'); break;
      case 'followUp': qb.orderBy('a.followUpAt', 'ASC', 'NULLS LAST').addOrderBy('a.updatedAt', 'DESC'); break;
      default: qb.orderBy('a.updatedAt', 'DESC');
    }
    // Lists don't need the long text fields.
    const rows = await qb.getMany();
    return rows.map((a) => ({ ...a, jobDescription: null, coverLetter: null }) as Application);
  }

  async findOne(userId: string, id: string): Promise<Application> {
    const app = await this.apps.findOne({ where: { id, userId } });
    if (!app) throw new NotFoundException('Application not found');
    return app;
  }

  async timeline(userId: string, id: string): Promise<ApplicationEvent[]> {
    await this.findOne(userId, id);
    return this.events.find({ where: { applicationId: id }, order: { createdAt: 'DESC' } });
  }

  async update(userId: string, id: string, dto: UpdateApplicationDto): Promise<Application> {
    const app = await this.findOne(userId, id);
    const { status, ...fields } = dto;
    Object.assign(app, fields);
    await this.apps.save(app);
    if (status && status !== app.status) return this.changeStatus(userId, id, { status });
    return this.findOne(userId, id);
  }

  async changeStatus(userId: string, id: string, dto: ChangeStatusDto): Promise<Application> {
    const app = await this.findOne(userId, id);
    const from = app.status;
    if (from === dto.status) return app;
    app.status = dto.status;
    this.applyStatusDefaults(app, dto.status);
    await this.apps.save(app);
    await this.log(id, 'status', { fromStatus: from, toStatus: dto.status, message: dto.note ?? null });
    return this.findOne(userId, id);
  }

  async addNote(userId: string, id: string, message: string): Promise<ApplicationEvent> {
    const app = await this.findOne(userId, id);
    await this.apps.save(app); // bumps updatedAt
    return this.log(id, 'note', { message });
  }

  async remove(userId: string, id: string): Promise<void> {
    const app = await this.findOne(userId, id);
    await this.apps.remove(app);
  }

  /** Used by the AI module to store results on an application. */
  async saveAiResult(userId: string, id: string, patch: Partial<Pick<Application, 'aiSummary' | 'coverLetter' | 'jobDescription'>>, message: string) {
    const app = await this.findOne(userId, id);
    Object.assign(app, patch);
    await this.apps.save(app);
    await this.log(id, 'ai', { message });
    return this.findOne(userId, id);
  }

  async stats(userId: string): Promise<ApplicationStats> {
    const all = await this.apps.find({ where: { userId } });
    const now = today();
    const byStatus = Object.fromEntries(APPLICATION_STATUSES.map((s) => [s, 0])) as Record<ApplicationStatus, number>;
    for (const a of all) byStatus[a.status]++;

    const sent = all.filter((a) => a.status !== 'wishlist').length;
    const responded = all.filter((a) => RESPONDED_STATUSES.includes(a.status)).length;
    const interviewed = byStatus.interview + byStatus.offer;
    const active = all.filter((a) => ACTIVE_STATUSES.includes(a.status));

    const countries = new Map<string, number>();
    for (const a of all) if (a.country) countries.set(a.country, (countries.get(a.country) ?? 0) + 1);

    const weeks = new Map<string, number>();
    for (const a of all) if (a.appliedAt) { const w = weekStart(a.appliedAt); weeks.set(w, (weeks.get(w) ?? 0) + 1); }

    return {
      total: all.length,
      byStatus,
      active: active.length,
      responseRate: sent ? Math.round((responded / sent) * 100) : 0,
      interviewRate: sent ? Math.round((interviewed / sent) * 100) : 0,
      followUpsDue: active
        .filter((a) => a.followUpAt && a.followUpAt <= now)
        .sort((x, y) => (x.followUpAt! < y.followUpAt! ? -1 : 1))
        .map(({ id, company, role, status, followUpAt }) => ({ id, company, role, status, followUpAt })),
      stale: active
        .map((a) => ({ id: a.id, company: a.company, role: a.role, status: a.status, daysSinceUpdate: daysBetween(toDate(a.updatedAt), now) }))
        .filter((a) => a.daysSinceUpdate >= STALE_AFTER_DAYS)
        .sort((x, y) => y.daysSinceUpdate - x.daysSinceUpdate),
      byCountry: [...countries].map(([country, count]) => ({ country, count })).sort((x, y) => y.count - x.count),
      appliedPerWeek: [...weeks].map(([week, count]) => ({ week, count })).sort((x, y) => (x.week < y.week ? -1 : 1)).slice(-12),
    };
  }

  /** Fill in dates that follow from a status: applied date, follow-up reminder, clearing reminders when closed. */
  private applyStatusDefaults(app: Application, status: ApplicationStatus) {
    if (status === 'applied') {
      app.appliedAt ??= today();
      app.followUpAt ??= addDays(app.appliedAt, FOLLOW_UP_AFTER_DAYS);
    }
    if (!ACTIVE_STATUSES.includes(status)) app.followUpAt = status === 'wishlist' ? app.followUpAt ?? null : null;
  }

  private log(applicationId: string, type: EventType, fields: Partial<ApplicationEvent>) {
    return this.events.save(this.events.create({ applicationId, type, fromStatus: null, toStatus: null, message: null, ...fields }));
  }
}

function toDate(d: Date | string): string {
  return (d instanceof Date ? d.toISOString() : new Date(d).toISOString()).slice(0, 10);
}

/** Monday of the week containing `date` (YYYY-MM-DD). */
export function weekStart(date: string): string {
  const d = new Date(`${date}T00:00:00Z`);
  const offset = (d.getUTCDay() + 6) % 7;
  d.setUTCDate(d.getUTCDate() - offset);
  return d.toISOString().slice(0, 10);
}
