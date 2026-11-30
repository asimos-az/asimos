import { Controller, Get, Param, Query } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Public } from '../auth/decorators.js';
import { PublicVacanciesService } from './public-vacancies.service.js';
import { type SearchVacanciesQuery, searchVacanciesSchema, vacancyIdSchema } from './vacancies.schemas.js';

@ApiTags('public')
@Public()
@Controller('public/vacancies')
export class PublicVacanciesController {
  constructor(private readonly vacancies: PublicVacanciesService) {}

  /** Search published vacancies: text, category, city, metro, distance, salary, work type, date. */
  @Get()
  search(@Query({ schema: searchVacanciesSchema }) query: SearchVacanciesQuery) {
    return this.vacancies.search(query);
  }

  @Get(':id')
  findOne(@Param('id', { schema: vacancyIdSchema }) id: string) {
    return this.vacancies.findOne(id);
  }
}
