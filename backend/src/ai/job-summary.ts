/** Structured summary of a job post, produced by the AI provider. */
export interface JobSummary {
  company: string | null;
  role: string | null;
  location: string | null;
  country: string | null;
  workMode: 'remote' | 'hybrid' | 'onsite' | 'unknown';
  employmentType: string | null;
  salary: string | null;
  /** Whether the post mentions visa sponsorship or relocation support. */
  visaSponsorship: 'yes' | 'no' | 'unknown';
  languages: string[];
  requirements: string[];
  niceToHave: string[];
  redFlags: string[];
  /** 0–100 fit between the post and the user's profile. */
  matchScore: number;
  matchReasons: string[];
  missingSkills: string[];
  provider: string;
}

export interface CandidateProfile {
  name: string;
  headline: string | null;
  location: string | null;
  skills: string[];
  summary: string | null;
}

export interface CoverLetterRequest {
  profile: CandidateProfile;
  company: string;
  role: string;
  jobDescription: string | null;
  tone: 'professional' | 'friendly' | 'concise';
  language: string;
  maxWords: number;
}

export interface AiProvider {
  readonly name: string;
  summarizeJob(jobText: string, profile: CandidateProfile): Promise<JobSummary>;
  coverLetter(req: CoverLetterRequest): Promise<string>;
}
