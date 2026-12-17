import { weekStart } from './applications.service';

describe('weekStart', () => {
  it('returns the Monday of the week', () => {
    expect(weekStart('2026-12-17')).toBe('2026-12-14'); // Thursday
    expect(weekStart('2026-12-14')).toBe('2026-12-14'); // Monday
    expect(weekStart('2026-12-20')).toBe('2026-12-14'); // Sunday
  });
});
