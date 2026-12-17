import { Column, CreateDateColumn, Entity, OneToMany, PrimaryGeneratedColumn } from 'typeorm';
import { Application } from '../applications/application.entity';

@Entity('users')
export class User {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ unique: true })
  email!: string;

  @Column({ select: false })
  passwordHash!: string;

  @Column()
  name!: string;

  /** Profile used by the AI helpers (match score, cover letters). */
  @Column({ type: 'varchar', nullable: true })
  headline!: string | null;

  @Column({ type: 'varchar', nullable: true })
  location!: string | null;

  @Column({ type: 'simple-json', nullable: true })
  skills!: string[] | null;

  @Column({ type: 'text', nullable: true })
  summary!: string | null;

  @OneToMany(() => Application, (a) => a.user)
  applications!: Application[];

  @CreateDateColumn()
  createdAt!: Date;
}
