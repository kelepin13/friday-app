import { JobSummary } from './job-summary';

const str = (v: unknown): string | null => (typeof v === 'string' && v.trim() ? v.trim().slice(0, 300) : null);
const list = (v: unknown, max: number): string[] =>
  Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string' && !!x.trim()).map((x) => x.trim().slice(0, 200)).slice(0, max) : [];
const oneOf = <T extends string>(v: unknown, options: readonly T[], fallback: T): T =>
  (options as readonly unknown[]).includes(v) ? (v as T) : fallback;

/** Coerce whatever the model returned into a safe, well-formed JobSummary. */
export function normalizeSummary(raw: Record<string, unknown>, provider: string): JobSummary {
  const score = Number(raw.matchScore);
  return {
    company: str(raw.company),
    role: str(raw.role),
    location: str(raw.location),
    country: str(raw.country),
    workMode: oneOf(raw.workMode, ['remote', 'hybrid', 'onsite', 'unknown'] as const, 'unknown'),
    employmentType: str(raw.employmentType),
    salary: str(raw.salary),
    visaSponsorship: oneOf(raw.visaSponsorship, ['yes', 'no', 'unknown'] as const, 'unknown'),
    languages: list(raw.languages, 6),
    requirements: list(raw.requirements, 8),
    niceToHave: list(raw.niceToHave, 6),
    redFlags: list(raw.redFlags, 4),
    matchScore: Number.isFinite(score) ? Math.max(0, Math.min(100, Math.round(score))) : 0,
    matchReasons: list(raw.matchReasons, 4),
    missingSkills: list(raw.missingSkills, 6),
    provider,
  };
}
