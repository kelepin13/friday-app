import { Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

let warned = false;

/** JWT_SECRET is required in production; development falls back to a fixed secret with a warning. */
export function jwtSecret(config: ConfigService): string {
  const secret = config.get<string>('JWT_SECRET');
  if (secret && secret !== 'change-me') return secret;
  if (config.get<string>('NODE_ENV') === 'production') throw new Error('JWT_SECRET must be set in production');
  if (!warned) { new Logger('Auth').warn('JWT_SECRET not set: using an insecure development secret'); warned = true; }
  return 'dev-only-insecure-secret';
}
