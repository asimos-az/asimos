import { Module } from '@nestjs/common';
import { DatabaseModule } from '../database/database.module.js';
import { MeController } from './me.controller.js';

@Module({ imports: [DatabaseModule], controllers: [MeController] })
export class MeModule {}
