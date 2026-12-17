import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsInt, IsOptional, IsString, IsUUID, Max, MaxLength, Min, MinLength } from 'class-validator';

export class AnalyzeJobDto {
  @ApiProperty({ description: 'The job post text, pasted from the website' })
  @IsString() @MinLength(30) @MaxLength(20000)
  jobText!: string;

  @ApiPropertyOptional({ description: 'Store the result on this application' })
  @IsOptional() @IsUUID()
  applicationId?: string;
}

export class CoverLetterDto {
  @ApiProperty()
  @IsUUID()
  applicationId!: string;

  @ApiPropertyOptional({ enum: ['professional', 'friendly', 'concise'], default: 'professional' })
  @IsOptional() @IsIn(['professional', 'friendly', 'concise'])
  tone?: 'professional' | 'friendly' | 'concise';

  @ApiPropertyOptional({ example: 'English', default: 'English' })
  @IsOptional() @IsString() @MaxLength(30)
  language?: string;

  @ApiPropertyOptional({ default: 300, minimum: 100, maximum: 500 })
  @IsOptional() @IsInt() @Min(100) @Max(500)
  maxWords?: number;
}
