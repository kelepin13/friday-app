import { Column, CreateDateColumn, Entity, ManyToOne, PrimaryGeneratedColumn } from 'typeorm';
import { Application } from './application.entity';

export type EventType = 'created' | 'status' | 'note' | 'ai';

/** Timeline entry: every status change, note and AI action on an application. */
@Entity('application_events')
export class ApplicationEvent {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column()
  applicationId!: string;

  @ManyToOne(() => Application, (a) => a.events, { onDelete: 'CASCADE' })
  application!: Application;

  @Column({ type: 'varchar' })
  type!: EventType;

  @Column({ type: 'varchar', nullable: true })
  fromStatus!: string | null;

  @Column({ type: 'varchar', nullable: true })
  toStatus!: string | null;

  @Column({ type: 'text', nullable: true })
  message!: string | null;

  @CreateDateColumn()
  createdAt!: Date;
}
