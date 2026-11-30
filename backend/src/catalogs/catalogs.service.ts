import { Injectable } from '@nestjs/common';
import { InjectSql, type Sql } from '../database/database.module.js';

export interface CityDto { id: number; name: string; slug: string; hasMetro: boolean; lat: number | null; lng: number | null }
export interface MetroStationDto { id: number; name: string; lat: number; lng: number }
export interface MetroLineDto { id: number; code: string; name: string; color: string; cityId: number; stations: MetroStationDto[] }
export interface CategoryDto { id: number; name: string; slug: string; activeVacancies: number }
export interface CatalogsDto { cities: CityDto[]; metroLines: MetroLineDto[]; categories: CategoryDto[] }

@Injectable()
export class CatalogsService {
  constructor(@InjectSql() private readonly sql: Sql) {}

  async all(): Promise<CatalogsDto> {
    const [cities, lines, stations, categories] = await Promise.all([
      this.sql<{ id: number; name: string; slug: string; has_metro: boolean; lat: number | null; lng: number | null }[]>`
        select id, name, slug, has_metro,
               extensions.st_y(location::extensions.geometry) as lat,
               extensions.st_x(location::extensions.geometry) as lng
        from public.cities where is_active order by sort_order, name`,
      this.sql<{ id: number; code: string; name: string; color: string; city_id: number }[]>`
        select id, code, name, color, city_id from public.metro_lines order by sort_order`,
      this.sql<{ id: number; line_id: number; name: string; lat: number; lng: number }[]>`
        select id, line_id, name,
               extensions.st_y(location::extensions.geometry) as lat,
               extensions.st_x(location::extensions.geometry) as lng
        from public.metro_stations where is_active order by line_id, sort_order`,
      this.sql<{ id: number; name: string; slug: string; active_vacancies: number }[]>`
        select c.id, c.name, c.slug,
               (select count(*)::int from public.vacancies v where v.category_id = c.id and v.status = 'published') as active_vacancies
        from public.categories c where c.is_visible order by c.sort_order, c.name`,
    ]);

    return {
      cities: cities.map((c) => ({ id: c.id, name: c.name, slug: c.slug, hasMetro: c.has_metro, lat: c.lat, lng: c.lng })),
      metroLines: lines.map((l) => ({
        id: l.id, code: l.code, name: l.name, color: l.color, cityId: l.city_id,
        stations: stations.filter((s) => s.line_id === l.id).map((s) => ({ id: s.id, name: s.name, lat: s.lat, lng: s.lng })),
      })),
      categories: categories.map((c) => ({ id: c.id, name: c.name, slug: c.slug, activeVacancies: c.active_vacancies })),
    };
  }
}
