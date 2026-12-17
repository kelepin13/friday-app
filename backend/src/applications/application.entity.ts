import { Column, CreateDateColumn, Entity, Index, ManyToOne, OneToMany, PrimaryGeneratedColumn, UpdateDateColumn } from 'typeorm';
import { User } from '../users/user.entity';
import { ApplicationEvent } from './application-event.entity';
import type { ApplicationStatus } from './application-status';
import type { JobSummary } from '../ai/job-summary';

@Entity('applications')
@Index(['userId', 'status'])
export class Application {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column()
  userId!: string;

  @ManyToOne(() => User, (u) => u.applications, { onDelete: 'CASCADE' })
  user!: User;

  @Column()
  company!: string;

  @Column()
  role!: string;

  @Column({ type: 'varchar', nullable: true })
  location!: string | null;

  @Column({ type: 'varchar', nullable: true })
  country!: string | null;

  @Column({ type: 'varchar', nullable: true })
  url!: string | null;

  /** Where the job was found: LinkedIn, company site, referral… */
  @Column({ type: 'varchar', nullable: true })
  source!: string | null;

  @Column({ type: 'varchar', default: 'wishlist' })
  status!: ApplicationStatus;

  @Column({ type: 'varchar', nullable: true })
  salary!: string | null;

  @Column({ type: 'date', nullable: true })
  appliedAt!: string | null;

  @Column({ type: 'date', nullable: true })
  followUpAt!: string | null;

  /** What to do on the follow-up date, e.g. "Send thank-you email" (set from the app or by the Friday assistant). */
  @Column({ type: 'varchar', nullable: true })
  nextAction!: string | null;

  @Column({ type: 'varchar', nullable: true })
  contactName!: string | null;

  @Column({ type: 'varchar', nullable: true })
  contactEmail!: string | null;

  @Column({ type: 'varchar', nullable: true })
  contactLinkedin!: string | null;

  @Column({ type: 'text', nullable: true })
  notes!: string | null;

  /** The pasted job post, kept for AI features. */
  @Column({ type: 'text', nullable: true })
  jobDescription!: string | null;

  @Column({ type: 'simple-json', nullable: true })
  aiSummary!: JobSummary | null;

  @Column({ type: 'text', nullable: true })
  coverLetter!: string | null;

  @OneToMany(() => ApplicationEvent, (e) => e.application)
  events!: ApplicationEvent[];

  @CreateDateColumn()
  createdAt!: Date;

  @UpdateDateColumn()
  updatedAt!: Date;
}
