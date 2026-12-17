import { ApiProperty, ApiPropertyOptional, PartialType } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsEmail, IsIn, IsISO8601, IsOptional, IsString, IsUrl, MaxLength, MinLength, ValidateIf } from 'class-validator';
import { APPLICATION_STATUSES, ApplicationStatus } from '../application-status';

const emptyToNull = ({ value }: { value: unknown }) => (value === '' ? null : value);

export class CreateApplicationDto {
  @ApiProperty({ example: 'Booking.com' })
  @IsString() @MinLength(1) @MaxLength(150)
  company!: string;

  @ApiProperty({ example: 'Backend Developer' })
  @IsString() @MinLength(1) @MaxLength(150)
  role!: string;

  @ApiPropertyOptional({ example: 'Amsterdam' })
  @IsOptional() @Transform(emptyToNull) @IsString() @MaxLength(150)
  location?: string | null;

  @ApiPropertyOptional({ example: 'Netherlands' })
  @IsOptional() @Transform(emptyToNull) @IsString() @MaxLength(100)
  country?: string | null;

  @ApiPropertyOptional({ example: 'https://jobs.booking.com/123' })
  @IsOptional() @Transform(emptyToNull) @ValidateIf((o) => o.url !== null) @IsUrl({ require_protocol: true }) @MaxLength(1000)
  url?: string | null;

  @ApiPropertyOptional({ example: 'LinkedIn' })
  @IsOptional() @Transform(emptyToNull) @IsString() @MaxLength(100)
  source?: string | null;

  @ApiPropertyOptional({ enum: APPLICATION_STATUSES, default: 'wishlist' })
  @IsOptional() @IsIn(APPLICATION_STATUSES)
  status?: ApplicationStatus;

  @ApiPropertyOptional({ example: '€55,000 – €65,000' })
  @IsOptional() @Transform(emptyToNull) @IsString() @MaxLength(100)
  salary?: string | null;

  @ApiPropertyOptional({ example: '2026-12-10' })
  @IsOptional() @Transform(emptyToNull) @ValidateIf((o) => o.appliedAt !== null) @IsISO8601({ strict: true })
  appliedAt?: string | null;

  @ApiPropertyOptional({ example: '2026-12-17' })
  @IsOptional() @Transform(emptyToNull) @ValidateIf((o) => o.followUpAt !== null) @IsISO8601({ strict: true })
  followUpAt?: string | null;

  @ApiPropertyOptional({ example: 'Send a thank-you email' })
  @IsOptional() @Transform(emptyToNull) @IsString() @MaxLength(500)
  nextAction?: string | null;

  @ApiPropertyOptional() @IsOptional() @Transform(emptyToNull) @IsString() @MaxLength(150)
  contactName?: string | null;

  @ApiPropertyOptional() @IsOptional() @Transform(emptyToNull) @ValidateIf((o) => o.contactEmail !== null) @IsEmail() @MaxLength(200)
  contactEmail?: string | null;

  @ApiPropertyOptional() @IsOptional() @Transform(emptyToNull) @IsString() @MaxLength(300)
  contactLinkedin?: string | null;

  @ApiPropertyOptional() @IsOptional() @Transform(emptyToNull) @IsString() @MaxLength(5000)
  notes?: string | null;

  @ApiPropertyOptional({ description: 'Pasted job post (used by the AI helpers)' })
  @IsOptional() @Transform(emptyToNull) @IsString() @MaxLength(20000)
  jobDescription?: string | null;
}

export class UpdateApplicationDto extends PartialType(CreateApplicationDto) {}

export class ChangeStatusDto {
  @ApiProperty({ enum: APPLICATION_STATUSES })
  @IsIn(APPLICATION_STATUSES)
  status!: ApplicationStatus;

  @ApiPropertyOptional({ example: 'Recruiter called, technical interview next week' })
  @IsOptional() @IsString() @MaxLength(1000)
  note?: string;
}

export class AddNoteDto {
  @ApiProperty({ example: 'Sent a follow-up email to the recruiter' })
  @IsString() @MinLength(1) @MaxLength(2000)
  message!: string;
}

export class ListApplicationsQuery {
  @ApiPropertyOptional({ description: 'Comma-separated statuses, e.g. applied,interview' })
  @IsOptional() @IsString()
  status?: string;

  @ApiPropertyOptional({ description: 'Search company, role, location or country' })
  @IsOptional() @IsString() @MaxLength(100)
  q?: string;

  @ApiPropertyOptional({ enum: ['updated', 'created', 'followUp', 'company'], default: 'updated' })
  @IsOptional() @IsIn(['updated', 'created', 'followUp', 'company'])
  sort?: 'updated' | 'created' | 'followUp' | 'company';
}
