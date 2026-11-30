import { Module } from '@nestjs/common';
import { DatabaseModule } from '../database/database.module.js';
import { CatalogsController } from './catalogs.controller.js';
import { CatalogsService } from './catalogs.service.js';

@Module({ imports: [DatabaseModule], controllers: [CatalogsController], providers: [CatalogsService] })
export class CatalogsModule {}
