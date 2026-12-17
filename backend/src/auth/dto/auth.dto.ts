import { ApiProperty } from '@nestjs/swagger';
import { IsEmail, IsString, MaxLength, MinLength } from 'class-validator';

export class RegisterDto {
  @ApiProperty({ example: 'kelvin@example.com' })
  @IsEmail() @MaxLength(200)
  email!: string;

  @ApiProperty({ example: 'a-long-password', minLength: 8 })
  @IsString() @MinLength(8) @MaxLength(100)
  password!: string;

  @ApiProperty({ example: 'Kelvin Harianto' })
  @IsString() @MinLength(1) @MaxLength(100)
  name!: string;
}

export class LoginDto {
  @ApiProperty({ example: 'kelvin@example.com' })
  @IsEmail()
  email!: string;

  @ApiProperty({ example: 'a-long-password' })
  @IsString() @MaxLength(100)
  password!: string;
}
