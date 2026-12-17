import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { User } from './user.entity';
import { UpdateProfileDto } from './dto/update-profile.dto';

@Injectable()
export class UsersService {
  constructor(@InjectRepository(User) private readonly users: Repository<User>) {}

  async create(email: string, passwordHash: string, name: string): Promise<User> {
    const normalized = email.trim().toLowerCase();
    if (await this.users.exist({ where: { email: normalized } })) {
      throw new ConflictException('An account with this email already exists');
    }
    const saved = await this.users.save(this.users.create({ email: normalized, passwordHash, name }));
    return this.findById(saved.id);
  }

  /** Includes the password hash: only for login. */
  findByEmailWithPassword(email: string): Promise<User | null> {
    return this.users
      .createQueryBuilder('u')
      .addSelect('u.passwordHash')
      .where('u.email = :email', { email: email.trim().toLowerCase() })
      .getOne();
  }

  async findById(id: string): Promise<User> {
    const user = await this.users.findOne({ where: { id } });
    if (!user) throw new NotFoundException('User not found');
    return user;
  }

  async updateProfile(id: string, dto: UpdateProfileDto): Promise<User> {
    await this.findById(id);
    await this.users.update(id, dto);
    return this.findById(id);
  }
}
