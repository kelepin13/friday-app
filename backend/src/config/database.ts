import { TypeOrmModuleOptions } from '@nestjs/typeorm';
import { ConfigService } from '@nestjs/config';
import { User } from '../users/user.entity';
import { Application } from '../applications/application.entity';
import { ApplicationEvent } from '../applications/application-event.entity';

export const ENTITIES = [User, Application, ApplicationEvent];

/** SQLite for local development and tests, PostgreSQL for production. */
export function databaseOptions(config: ConfigService): TypeOrmModuleOptions {
  const type = config.get<string>('DB_TYPE', 'sqlite');
  if (type === 'postgres') {
    return {
      type: 'postgres',
      url: config.get<string>('DATABASE_URL'),
      entities: ENTITIES,
      // Fine for a portfolio project; switch to migrations before real production use.
      synchronize: config.get<string>('DB_SYNC', 'true') === 'true',
    };
  }
  return {
    type: 'better-sqlite3',
    database: config.get<string>('SQLITE_PATH', 'jobhunt.sqlite'),
    entities: ENTITIES,
    synchronize: true,
  };
}
