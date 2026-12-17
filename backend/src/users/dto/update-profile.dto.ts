import { ApiPropertyOptional } from '@nestjs/swagger';
import { ArrayMaxSize, IsArray, IsOptional, IsString, MaxLength } from 'class-validator';

export class UpdateProfileDto {
  @ApiPropertyOptional({ example: 'Kelvin Harianto' })
  @IsOptional() @IsString() @MaxLength(100)
  name?: string;

  @ApiPropertyOptional({ example: 'Full-Stack Developer (NestJS, Flutter, Angular)' })
  @IsOptional() @IsString() @MaxLength(150)
  headline?: string;

  @ApiPropertyOptional({ example: 'Jakarta, Indonesia' })
  @IsOptional() @IsString() @MaxLength(100)
  location?: string;

  @ApiPropertyOptional({ example: ['TypeScript', 'NestJS', 'Flutter', 'PostgreSQL'] })
  @IsOptional() @IsArray() @ArrayMaxSize(50) @IsString({ each: true }) @MaxLength(50, { each: true })
  skills?: string[];

  @ApiPropertyOptional({ description: 'Short career summary used for cover letters' })
  @IsOptional() @IsString() @MaxLength(3000)
  summary?: string;
}
