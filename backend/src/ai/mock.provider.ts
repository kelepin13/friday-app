import { AiProvider, CandidateProfile, CoverLetterRequest, JobSummary } from './job-summary';

const TECH = [
  'TypeScript', 'JavaScript', 'Node.js', 'NestJS', 'Express', 'React', 'Next.js', 'Angular', 'Vue', 'Flutter', 'Dart',
  'Kotlin', 'Swift', 'Java', 'Spring', 'Python', 'Django', 'Go', 'C#', '.NET', 'PHP', 'Laravel', 'Ruby',
  'PostgreSQL', 'MySQL', 'MongoDB', 'Redis', 'Kafka', 'RabbitMQ', 'Docker', 'Kubernetes', 'AWS', 'GCP', 'Azure',
  'GraphQL', 'REST', 'CI/CD', 'Git', 'Terraform', 'SQL', 'Prisma', 'TypeORM', 'Jest',
];
const COUNTRIES = ['Netherlands', 'Germany', 'Poland', 'Portugal', 'Spain', 'France', 'Belgium', 'Ireland', 'United Kingdom',
  'Sweden', 'Denmark', 'Austria', 'Switzerland', 'Indonesia', 'Singapore', 'Malaysia', 'Australia', 'United States'];

const has = (text: string, word: string) => new RegExp(`(^|[^a-z0-9])${word.toLowerCase().replace(/[.*+?^${}()|[\]\\/]/g, '\\$&')}([^a-z0-9]|$)`).test(text);

/**
 * Offline stand-in used when GEMINI_API_KEY is not set (development, tests, demos without a key).
 * Uses simple keyword rules, so results are rough but deterministic.
 */
export class MockProvider implements AiProvider {
  readonly name = 'mock';

  async summarizeJob(jobText: string, profile: CandidateProfile): Promise<JobSummary> {
    const text = jobText.toLowerCase();
    const lines = jobText.split('\n').map((l) => l.trim()).filter(Boolean);
    const field = (label: string) => lines.find((l) => l.toLowerCase().startsWith(`${label}:`))?.slice(label.length + 1).trim() || null;

    const asked = TECH.filter((t) => has(text, t));
    const mine = new Set(profile.skills.map((s) => s.toLowerCase()));
    const matched = asked.filter((t) => mine.has(t.toLowerCase()));
    const missing = asked.filter((t) => !mine.has(t.toLowerCase()));
    const bullets = lines.filter((l) => /^[-•*]\s+/.test(l)).map((l) => l.replace(/^[-•*]\s+/, ''));

    return {
      company: field('company'),
      role: field('role') ?? field('title') ?? lines.find((l) => /(developer|engineer|consultant|designer|analyst)/i.test(l)) ?? null,
      location: field('location'),
      country: COUNTRIES.find((c) => has(text, c)) ?? null,
      workMode: /remote/.test(text) ? (/hybrid/.test(text) ? 'hybrid' : 'remote') : /hybrid/.test(text) ? 'hybrid' : /on-?site|office/.test(text) ? 'onsite' : 'unknown',
      employmentType: /part[- ]time/.test(text) ? 'Part-time' : /full[- ]time/.test(text) ? 'Full-time' : /contract|freelance/.test(text) ? 'Contract' : null,
      salary: jobText.match(/(?:€|EUR|\$|USD|£|zł|PLN)\s?[\d.,]+(?:\s?[kK])?(?:\s?[-–]\s?(?:€|EUR|\$|USD|£|zł|PLN)?\s?[\d.,]+(?:\s?[kK])?)?/)?.[0] ?? null,
      visaSponsorship: /visa sponsor|relocation (support|package|assistance)/.test(text) ? 'yes'
        : /(must|need to) (have|hold) .{0,30}(work permit|right to work)|no visa sponsorship|eu citizens? only/.test(text) ? 'no' : 'unknown',
      languages: ['English', 'German', 'Dutch', 'Polish', 'Portuguese', 'Spanish', 'French'].filter((l) => has(text, l)),
      requirements: bullets.slice(0, 8),
      niceToHave: [],
      redFlags: /unpaid|trial period without pay|commission only/.test(text) ? ['Mentions unpaid or commission-only work'] : [],
      matchScore: asked.length ? Math.round((matched.length / asked.length) * 100) : 50,
      matchReasons: matched.length ? [`You already use ${matched.slice(0, 5).join(', ')}`] : [],
      missingSkills: missing.slice(0, 6),
      provider: this.name,
    };
  }

  async coverLetter(req: CoverLetterRequest): Promise<string> {
    const p = req.profile;
    const skills = p.skills.slice(0, 4).join(', ');
    return [
      'Dear Hiring Team,',
      '',
      `I am excited to apply for the ${req.role} position at ${req.company}.${p.headline ? ` I am a ${p.headline}` : ''}${p.location ? ` based in ${p.location}` : ''}.`,
      skills ? `My main tools are ${skills}, and I enjoy turning requirements into reliable, well-tested software.` : '',
      p.summary ? p.summary : '',
      `I would be glad to bring this experience to ${req.company} and to discuss how I can help your team.`,
      '',
      'Kind regards,',
      p.name,
      '',
      '(Draft generated offline. Set GEMINI_API_KEY for a tailored letter.)',
    ].filter((l, i, a) => l !== '' || a[i - 1] !== '').join('\n');
  }
}
