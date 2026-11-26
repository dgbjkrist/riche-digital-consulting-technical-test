import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { User } from './entities/user.entity.js';

@Injectable()
export class UsersService {
  constructor(
    @InjectRepository(User)
    private readonly users: Repository<User>,
  ) {}

  findById(id: string) {
    return this.users.findOne({ where: { id } });
  }

  findByPhone(phoneNumber: string) {
    return this.users.findOne({ where: { phoneNumber } });
  }

  async findOrCreateByPhone(phoneNumber: string): Promise<User> {
    const existing = await this.findByPhone(phoneNumber);
    if (existing) {
      return existing;
    }
    const user = this.users.create({ phoneNumber });
    return this.users.save(user);
  }
}
