import { GeminiProvider } from './gemini.provider';
import { normalizeSummary } from './normalize';

const profile = { name: 'Kelvin', headline: 'Developer', location: 'Jakarta', skills: ['TypeScript'], summary: null };

describe('GeminiProvider', () => {
  afterEach(() => jest.restoreAllMocks());

  it('sends the key in a header and parses the JSON answer', async () => {
    const answer = { company: 'Nordwave', role: 'Dev', workMode: 'remote', visaSponsorship: 'maybe', matchScore: 140, requirements: ['TS', 3] };
    const fetchMock = jest.spyOn(global, 'fetch').mockResolvedValue(
      new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify(answer) }] } }] }), { status: 200 }),
    );
    const res = await new GeminiProvider('KEY', 'gemini-test').summarizeJob('job text', profile);

    const [url, init] = fetchMock.mock.calls[0] as [string, RequestInit];
    expect(url).toContain('/models/gemini-test:generateContent');
    expect(url).not.toContain('KEY');
    expect((init.headers as Record<string, string>)['x-goog-api-key']).toBe('KEY');
    expect(res).toMatchObject({ company: 'Nordwave', workMode: 'remote', visaSponsorship: 'unknown', matchScore: 100, requirements: ['TS'], provider: 'gemini' });
  });

  it('turns API errors into a 502', async () => {
    jest.spyOn(global, 'fetch').mockResolvedValue(new Response('quota', { status: 429 }));
    await expect(new GeminiProvider('KEY', 'm').coverLetter({ profile, company: 'A', role: 'B', jobDescription: null, tone: 'concise', language: 'English', maxWords: 200 }))
      .rejects.toThrow('AI rate limit reached');
  });
});

describe('normalizeSummary', () => {
  it('fills safe defaults for missing fields', () => {
    expect(normalizeSummary({}, 'x')).toMatchObject({ company: null, workMode: 'unknown', matchScore: 0, languages: [], provider: 'x' });
  });
});
