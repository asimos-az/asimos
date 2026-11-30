import { z } from 'zod';

const csvInts = z
  .string()
  .transform((s) => s.split(',').map((x) => x.trim()).filter(Boolean).map(Number))
  .pipe(z.array(z.number().int().positive()).max(30));

export const employmentTypes = ['full_time', 'part_time', 'shift', 'flexible'] as const;

export const searchVacanciesSchema = z
  .object({
    q: z.string().trim().min(1).max(80).optional(),
    categoryIds: csvInts.optional(),
    cityId: z.coerce.number().int().positive().optional(),
    stationIds: csvInts.optional(),
    lat: z.coerce.number().min(-90).max(90).optional(),
    lng: z.coerce.number().min(-180).max(180).optional(),
    radiusM: z.coerce.number().int().min(500).max(50000).optional(),
    salaryMin: z.coerce.number().min(0).max(1_000_000).optional(),
    employmentTypes: z
      .string()
      .transform((s) => s.split(',').map((x) => x.trim()).filter(Boolean))
      .pipe(z.array(z.enum(employmentTypes)).max(4))
      .optional(),
    postedWithin: z.enum(['today', '3d', '7d']).optional(),
    sort: z.enum(['newest', 'nearest', 'salary']).default('newest'),
    page: z.coerce.number().int().min(1).max(500).default(1),
    limit: z.coerce.number().int().min(1).max(50).default(20),
  })
  .refine((v) => (v.lat === undefined) === (v.lng === undefined), { message: 'lat and lng go together', path: ['lat'] })
  .refine((v) => v.radiusM === undefined || v.lat !== undefined, { message: 'radiusM needs lat and lng', path: ['radiusM'] })
  .refine((v) => v.sort !== 'nearest' || v.lat !== undefined, { message: 'sort=nearest needs lat and lng', path: ['sort'] });

export type SearchVacanciesQuery = z.infer<typeof searchVacanciesSchema>;

export const vacancyIdSchema = z.uuid();
