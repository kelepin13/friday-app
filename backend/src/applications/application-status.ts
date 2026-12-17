export const APPLICATION_STATUSES = [
  'wishlist',   // saved, not applied yet
  'applied',
  'screening',  // recruiter call / HR screen
  'interview',
  'offer',
  'rejected',
  'ghosted',    // no answer for a long time
  'withdrawn',
] as const;

export type ApplicationStatus = (typeof APPLICATION_STATUSES)[number];

/** Still waiting for or moving through the process. */
export const ACTIVE_STATUSES: ApplicationStatus[] = ['applied', 'screening', 'interview', 'offer'];
/** The company answered (positively or not). */
export const RESPONDED_STATUSES: ApplicationStatus[] = ['screening', 'interview', 'offer', 'rejected'];

/** Days after applying before a follow-up is suggested. */
export const FOLLOW_UP_AFTER_DAYS = 7;
/** Days without any update before an application counts as stale. */
export const STALE_AFTER_DAYS = 21;
