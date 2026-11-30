import { Injectable, NotFoundException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { Env } from '../config/env.js';
import type { PendingQuery, Row as PgRow } from 'postgres';
import { InjectSql, type Sql } from '../database/database.module.js';
import type { SearchVacanciesQuery } from './vacancies.schemas.js';

export interface MetroRef { id: number; name: string; line: string; color: string; distanceM: number | null }
export interface SalaryDto { type: 'fixed' | 'range' | 'negotiable'; min: number | null; max: number | null; period: string }

export interface VacancyCardDto {
  id: string;
  title: string;
  business: { id: string; name: string; logoUrl: string | null; verified: boolean };
  category: { id: number; name: string } | null;
  salary: SalaryDto;
  city: { id: number; name: string } | null;
  address: string | null;
  lat: number | null;
  lng: number | null;
  distanceM: number | null;
  metro: MetroRef[];
  employmentType: string | null;
  workStart: string | null;
  workEnd: string | null;
  publishedAt: string;
  isNew: boolean;
}

export interface VacancyDetailDto extends VacancyCardDto {
  description: string;
  workDays: number[];
  branchName: string | null;
  expiresAt: string;
  businessActiveVacancies: number;
  questions: { id: string; kind: string; question: string; options: string[]; required: boolean }[];
}

export interface VacancyPageDto { items: VacancyCardDto[]; total: number; page: number; limit: number }

type Row = {
  id: string; title: string; description?: string;
  business_id: string; business_name: string; logo_path: string | null; business_status: string;
  category_id: number | null; category_name: string | null;
  salary_type: SalaryDto['type']; salary_min: string | null; salary_max: string | null; salary_period: string;
  city_id: number | null; city_name: string | null; address: string | null; lat: number | null; lng: number | null;
  distance_m: number | null; metro: MetroRef[]; employment_type: string | null;
  work_start: string | null; work_end: string | null; published_at: Date; total?: number;
};

const NEW_WINDOW_MS = 24 * 60 * 60 * 1000;

@Injectable()
export class PublicVacanciesService {
  private readonly logoBase: string;

  constructor(@InjectSql() private readonly sql: Sql, config: ConfigService<Env, true>) {
    this.logoBase = `${config.get('SUPABASE_URL', { infer: true }).replace(/\/$/, '')}/storage/v1/object/public/business-logos/`;
  }

  async search(q: SearchVacanciesQuery): Promise<VacancyPageDto> {
    const sql = this.sql;
    const point =
      q.lat !== undefined && q.lng !== undefined
        ? sql`extensions.st_setsrid(extensions.st_makepoint(${q.lng}, ${q.lat}), 4326)::extensions.geography`
        : null;
    const like = q.q ? `%${q.q.replace(/[\\%_]/g, (c) => `\\${c}`)}%` : null;
    const since = q.postedWithin === 'today' ? '1 day' : q.postedWithin === '3d' ? '3 days' : q.postedWithin === '7d' ? '7 days' : null;

    const order =
      q.sort === 'nearest' && point ? sql`distance_m asc nulls last, v.published_at desc`
      : q.sort === 'salary' ? sql`coalesce(v.salary_max, v.salary_min) desc nulls last, v.published_at desc`
      : sql`v.published_at desc`;

    const rows = await sql<Row[]>`
      select ${this.cardColumns(point)}, count(*) over ()::int as total
      ${this.cardFrom()}
      where v.status = 'published'
        ${like ? sql`and (v.search_vector @@ plainto_tsquery('simple', ${q.q!}) or v.title ilike ${like})` : sql``}
        ${q.categoryIds?.length ? sql`and v.category_id = any(${q.categoryIds}::smallint[])` : sql``}
        ${q.cityId ? sql`and v.city_id = ${q.cityId}` : sql``}
        ${q.stationIds?.length ? sql`and exists (select 1 from public.vacancy_metro_stations x where x.vacancy_id = v.id and x.station_id = any(${q.stationIds}::smallint[]))` : sql``}
        ${point && q.radiusM ? sql`and extensions.st_dwithin(v.location, ${point}, ${q.radiusM})` : sql``}
        ${q.salaryMin !== undefined ? sql`and coalesce(v.salary_max, v.salary_min) >= ${q.salaryMin}` : sql``}
        ${q.employmentTypes?.length ? sql`and v.employment_type = any(${q.employmentTypes}::public.employment_type[])` : sql``}
        ${since ? sql`and v.published_at >= now() - ${since}::interval` : sql``}
      order by ${order}
      limit ${q.limit} offset ${(q.page - 1) * q.limit}
    `;

    return { items: rows.map((r) => this.toCard(r)), total: rows[0]?.total ?? 0, page: q.page, limit: q.limit };
  }

  async findOne(id: string): Promise<VacancyDetailDto> {
    const sql = this.sql;
    const [row] = await sql<(Row & {
      description: string; work_days: number[]; branch_name: string | null; expires_at: Date; business_active: number;
    })[]>`
      select ${this.cardColumns(null)}, v.description, v.work_days, br.name as branch_name, v.expires_at,
             (select count(*)::int from public.vacancies o where o.business_id = v.business_id and o.status = 'published') as business_active
      ${this.cardFrom()}
      left join public.branches br on br.id = v.branch_id
      where v.id = ${id} and v.status = 'published'
    `;
    if (!row) throw new NotFoundException('Vacancy not found');

    const questions = await sql<{ id: string; kind: string; question: string; options: string[]; is_required: boolean }[]>`
      select id, kind, question, options, is_required from public.vacancy_questions
      where vacancy_id = ${id} order by sort_order
    `;

    return {
      ...this.toCard(row),
      description: row.description,
      workDays: row.work_days,
      branchName: row.branch_name,
      expiresAt: row.expires_at.toISOString(),
      businessActiveVacancies: row.business_active,
      questions: questions.map((q) => ({ id: q.id, kind: q.kind, question: q.question, options: q.options, required: q.is_required })),
    };
  }

  private cardColumns(point: PendingQuery<PgRow[]> | null) {
    const sql = this.sql;
    return sql`
      v.id, v.title,
      b.id as business_id, b.name as business_name, b.logo_path, b.status as business_status,
      c.id as category_id, c.name as category_name,
      v.salary_type, v.salary_min, v.salary_max, v.salary_period,
      ci.id as city_id, ci.name as city_name, v.address,
      extensions.st_y(v.location::extensions.geometry) as lat,
      extensions.st_x(v.location::extensions.geometry) as lng,
      ${point ? sql`round(extensions.st_distance(v.location, ${point}))::int` : sql`null::int`} as distance_m,
      coalesce((
        select jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'line', l.code, 'color', l.color, 'distanceM', vms.distance_m)
                         order by vms.distance_m nulls last)
        from public.vacancy_metro_stations vms
        join public.metro_stations s on s.id = vms.station_id
        join public.metro_lines l on l.id = s.line_id
        where vms.vacancy_id = v.id
      ), '[]'::jsonb) as metro,
      v.employment_type, to_char(v.work_start, 'HH24:MI') as work_start, to_char(v.work_end, 'HH24:MI') as work_end,
      v.published_at`;
  }

  private cardFrom() {
    return this.sql`
      from public.vacancies v
      join public.businesses b on b.id = v.business_id
      left join public.categories c on c.id = v.category_id
      left join public.cities ci on ci.id = v.city_id`;
  }

  private toCard(r: Row): VacancyCardDto {
    return {
      id: r.id,
      title: r.title,
      business: { id: r.business_id, name: r.business_name, logoUrl: r.logo_path ? this.logoBase + r.logo_path : null, verified: r.business_status === 'verified' },
      category: r.category_id ? { id: r.category_id, name: r.category_name! } : null,
      salary: { type: r.salary_type, min: r.salary_min === null ? null : Number(r.salary_min), max: r.salary_max === null ? null : Number(r.salary_max), period: r.salary_period },
      city: r.city_id ? { id: r.city_id, name: r.city_name! } : null,
      address: r.address,
      lat: r.lat,
      lng: r.lng,
      distanceM: r.distance_m,
      metro: r.metro,
      employmentType: r.employment_type,
      workStart: r.work_start,
      workEnd: r.work_end,
      publishedAt: r.published_at.toISOString(),
      isNew: Date.now() - r.published_at.getTime() < NEW_WINDOW_MS,
    };
  }
}
