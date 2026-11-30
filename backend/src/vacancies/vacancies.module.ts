import { Module } from '@nestjs/common';
import { DatabaseModule } from '../database/database.module.js';
import { PublicVacanciesController } from './public-vacancies.controller.js';
import { PublicVacanciesService } from './public-vacancies.service.js';

@Module({ imports: [DatabaseModule], controllers: [PublicVacanciesController], providers: [PublicVacanciesService] })
export class VacanciesModule {}
