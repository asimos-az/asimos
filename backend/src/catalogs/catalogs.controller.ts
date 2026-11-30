import { Controller, Get, Header } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Public } from '../auth/decorators.js';
import { CatalogsService } from './catalogs.service.js';

@ApiTags('public')
@Public()
@Controller('public/catalogs')
export class CatalogsController {
  constructor(private readonly catalogs: CatalogsService) {}

  /** Cities, metro lines with stations, and visible categories — for filters and forms. */
  @Get()
  @Header('Cache-Control', 'public, max-age=300')
  all() {
    return this.catalogs.all();
  }
}
