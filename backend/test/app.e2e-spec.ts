import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { setupApp } from '../src/setup';
import { today, addDays } from '../src/common/dates';

const JOB_POST = `Company: Nordwave
Role: Backend Developer
Location: Amsterdam, Netherlands (hybrid)
We offer visa sponsorship and relocation support. Salary €55,000 - €65,000.
- 3+ years with TypeScript and Node.js
- Experience with PostgreSQL and Docker
- Kubernetes is a plus
English required.`;

describe('Job Hunt Tracker API (e2e)', () => {
  let app: INestApplication;
  let http: ReturnType<typeof request>;
  let token: string;
  let otherToken: string;
  let appId: string;

  const auth = (t = token) => ({ Authorization: `Bearer ${t}` });

  beforeAll(async () => {
    process.env.SQLITE_PATH = ':memory:';
    process.env.GEMINI_API_KEY = '';
    process.env.JWT_SECRET = 'test-secret';
    const mod = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = mod.createNestApplication();
    setupApp(app);
    await app.init();
    http = request(app.getHttpServer());
  });

  afterAll(() => app.close());

  it('registers, rejects duplicates and logs in', async () => {
    const reg = await http.post('/api/auth/register').send({ email: 'Kelvin@Example.com', password: 'secret-pass', name: 'Kelvin' }).expect(201);
    expect(reg.body.accessToken).toBeDefined();
    expect(reg.body.user.email).toBe('kelvin@example.com');
    expect(reg.body.user.passwordHash).toBeUndefined();

    await http.post('/api/auth/register').send({ email: 'kelvin@example.com', password: 'secret-pass', name: 'K' }).expect(409);
    await http.post('/api/auth/login').send({ email: 'kelvin@example.com', password: 'wrong-pass' }).expect(401);
    const login = await http.post('/api/auth/login').send({ email: 'kelvin@example.com', password: 'secret-pass' }).expect(200);
    token = login.body.accessToken;

    process.env.ALLOWED_EMAILS = 'kelvin@example.com';
    await http.post('/api/auth/register').send({ email: 'stranger@example.com', password: 'secret-pass', name: 'S' }).expect(403);
    process.env.ALLOWED_EMAILS = '';
    const other = await http.post('/api/auth/register').send({ email: 'other@example.com', password: 'secret-pass', name: 'Other' }).expect(201);
    otherToken = other.body.accessToken;
  });

  it('rejects requests without a token and invalid input', async () => {
    await http.get('/api/applications').expect(401);
    await http.post('/api/auth/register').send({ email: 'bad', password: 'short', name: '' }).expect(400);
    await http.post('/api/applications').set(auth()).send({ company: 'X' }).expect(400);
    await http.post('/api/applications').set(auth()).send({ company: 'X', role: 'Y', status: 'hired' }).expect(400);
    await http.post('/api/applications').set(auth()).send({ company: 'X', role: 'Y', admin: true }).expect(400);
  });

  it('creates an application and fills in dates for "applied"', async () => {
    const res = await http.post('/api/applications').set(auth())
      .send({ company: 'Nordwave', role: 'Backend Developer', country: 'Netherlands', status: 'applied', url: '' }).expect(201);
    appId = res.body.id;
    expect(res.body.appliedAt).toBe(today());
    expect(res.body.followUpAt).toBe(addDays(today(), 7));
    expect(res.body.url).toBeNull();

    await http.post('/api/applications').set(auth()).send({ company: 'Vistula Soft', role: 'Full-Stack Engineer', country: 'Poland' }).expect(201);
    await http.post('/api/applications').set(auth())
      .send({ company: 'Lisbon Labs', role: 'Flutter Developer', country: 'Portugal', status: 'applied', appliedAt: '2026-11-01', followUpAt: '2026-11-08' }).expect(201);
  });

  it('lists with status filter, search and sorting', async () => {
    const all = await http.get('/api/applications').set(auth()).expect(200);
    expect(all.body).toHaveLength(3);
    const applied = await http.get('/api/applications?status=applied').set(auth()).expect(200);
    expect(applied.body.map((a: { company: string }) => a.company).sort()).toEqual(['Lisbon Labs', 'Nordwave']);
    const search = await http.get('/api/applications?q=poland').set(auth()).expect(200);
    expect(search.body).toHaveLength(1);
    const byCompany = await http.get('/api/applications?sort=company').set(auth()).expect(200);
    expect(byCompany.body[0].company).toBe('Lisbon Labs');
    await http.get('/api/applications?status=hired').set(auth()).expect(400);
  });

  it('keeps users apart', async () => {
    await http.get(`/api/applications/${appId}`).set(auth(otherToken)).expect(404);
    await http.patch(`/api/applications/${appId}`).set(auth(otherToken)).send({ notes: 'hack' }).expect(404);
    const list = await http.get('/api/applications').set(auth(otherToken)).expect(200);
    expect(list.body).toHaveLength(0);
  });

  it('changes status, logs the timeline and clears follow-ups when closed', async () => {
    const res = await http.post(`/api/applications/${appId}/status`).set(auth()).send({ status: 'interview', note: 'Tech interview on Monday' }).expect(200);
    expect(res.body.status).toBe('interview');
    const next = await http.patch(`/api/applications/${appId}`).set(auth()).send({ nextAction: 'Prepare system design', followUpAt: '2026-12-22' }).expect(200);
    expect(next.body).toMatchObject({ nextAction: 'Prepare system design', followUpAt: '2026-12-22' });
    await http.post(`/api/applications/${appId}/notes`).set(auth()).send({ message: 'Prepared system design' }).expect(201);
    const tl = await http.get(`/api/applications/${appId}/timeline`).set(auth()).expect(200);
    expect(tl.body.map((e: { type: string }) => e.type).sort()).toEqual(['created', 'note', 'status']);
    const statusEvent = tl.body.find((e: { type: string }) => e.type === 'status');
    expect(statusEvent).toMatchObject({ fromStatus: 'applied', toStatus: 'interview', message: 'Tech interview on Monday' });

    const lisbon = (await http.get('/api/applications?q=lisbon').set(auth())).body[0];
    const closed = await http.patch(`/api/applications/${lisbon.id}`).set(auth()).send({ status: 'rejected' }).expect(200);
    expect(closed.body.status).toBe('rejected');
    expect(closed.body.followUpAt).toBeNull();
  });

  it('computes stats', async () => {
    const res = await http.get('/api/applications/stats').set(auth()).expect(200);
    expect(res.body.total).toBe(3);
    expect(res.body.byStatus).toMatchObject({ wishlist: 1, interview: 1, rejected: 1, applied: 0 });
    expect(res.body.active).toBe(1);
    expect(res.body.responseRate).toBe(100);
    expect(res.body.interviewRate).toBe(50);
    expect(res.body.byCountry).toHaveLength(3);
    expect(res.body.appliedPerWeek.length).toBeGreaterThan(0);
  });

  it('analyses a job post with the mock provider and stores it', async () => {
    await http.patch('/api/me').set(auth()).send({ skills: ['TypeScript', 'Node.js', 'PostgreSQL', 'Flutter'], headline: 'Full-Stack Developer', location: 'Jakarta' }).expect(200);
    await http.post('/api/ai/analyze-job').set(auth()).send({ jobText: 'too short' }).expect(400);
    const res = await http.post('/api/ai/analyze-job').set(auth()).send({ jobText: JOB_POST, applicationId: appId }).expect(200);
    expect(res.body).toMatchObject({ company: 'Nordwave', role: 'Backend Developer', country: 'Netherlands', workMode: 'hybrid', visaSponsorship: 'yes', provider: 'mock' });
    expect(res.body.missingSkills).toEqual(expect.arrayContaining(['Docker', 'Kubernetes']));
    expect(res.body.matchScore).toBe(60);
    const stored = await http.get(`/api/applications/${appId}`).set(auth()).expect(200);
    expect(stored.body.aiSummary.matchScore).toBe(60);
    expect(stored.body.jobDescription).toContain('Nordwave');
    await http.post('/api/ai/analyze-job').set(auth(otherToken)).send({ jobText: JOB_POST, applicationId: appId }).expect(404);
  });

  it('writes a cover letter only when the profile has content', async () => {
    const other = (await http.post('/api/applications').set(auth(otherToken)).send({ company: 'A', role: 'B' })).body;
    await http.post('/api/ai/cover-letter').set(auth(otherToken)).send({ applicationId: other.id }).expect(400);
    const res = await http.post('/api/ai/cover-letter').set(auth()).send({ applicationId: appId, tone: 'friendly' }).expect(200);
    expect(res.body.coverLetter).toContain('Backend Developer');
    expect(res.body.coverLetter).toContain('Kelvin');
  });

  it('deletes an application', async () => {
    await http.delete(`/api/applications/${appId}`).set(auth()).expect(204);
    await http.get(`/api/applications/${appId}`).set(auth()).expect(404);
    await http.get('/api/applications/not-a-uuid').set(auth()).expect(400);
  });
});
