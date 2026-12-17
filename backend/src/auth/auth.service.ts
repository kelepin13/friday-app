import { ForbiddenException, Injectable, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcryptjs';
import { UsersService } from '../users/users.service';
import { User } from '../users/user.entity';
import { LoginDto, RegisterDto } from './dto/auth.dto';

export interface AuthResponse {
  accessToken: string;
  user: User;
}

@Injectable()
export class AuthService {
  constructor(private readonly users: UsersService, private readonly jwt: JwtService, private readonly config: ConfigService) {}

  /** ALLOWED_EMAILS (comma-separated) limits who can create an account; empty = anyone. */
  private canRegister(email: string): boolean {
    const allowed = (this.config.get<string>('ALLOWED_EMAILS') ?? '')
      .split(',').map((e) => e.trim().toLowerCase()).filter(Boolean);
    return allowed.length === 0 || allowed.includes(email.trim().toLowerCase());
  }

  async register(dto: RegisterDto): Promise<AuthResponse> {
    if (!this.canRegister(dto.email)) throw new ForbiddenException('Sign-ups are closed on this server');
    const hash = await bcrypt.hash(dto.password, 10);
    const user = await this.users.create(dto.email, hash, dto.name.trim());
    return this.issue(user);
  }

  async login(dto: LoginDto): Promise<AuthResponse> {
    const user = await this.users.findByEmailWithPassword(dto.email);
    // Same message for unknown email and wrong password, so accounts can't be probed.
    if (!user || !(await bcrypt.compare(dto.password, user.passwordHash))) {
      throw new UnauthorizedException('Invalid email or password');
    }
    return this.issue(await this.users.findById(user.id));
  }

  private issue(user: User): AuthResponse {
    return { accessToken: this.jwt.sign({ sub: user.id, email: user.email }), user };
  }
}
