# Asimos — DB sxemi

Supabase (Postgres 17 + PostGIS). Migrasiyalar: [`supabase/migrations/`](../supabase/migrations/).

## Giriş modeli

- Bazaya **yalnız backend (NestJS)** qoşulur (`service_role` və ya birbaşa Postgres bağlantısı).
- Web, admin və mobil tətbiq Supabase-dən **yalnız Auth** (giriş/qeydiyyat) üçün istifadə edir. Fayllar backend-in verdiyi imzalı (signed) linklərlə yüklənir.
- Bütün cədvəllərdə RLS aktivdir, `anon`/`authenticated` rollarına heç bir icazə verilməyib. Rollar və icazələr backend-də yoxlanılır.
- Admin rolu qeydiyyatda seçilə bilməz, yalnız əl ilə verilir.

## Cədvəllər (24)

| Qrup | Cədvəl | Nə saxlayır |
|---|---|---|
| Kataloq | `cities` | Şəhərlər (15) |
| | `metro_lines`, `metro_stations` | Bakı metrosu: 3 xətt, 27 stansiya, koordinatlarla |
| | `categories` | Vakansiya kateqoriyaları (14) |
| Hesablar | `profiles` | Hər istifadəçi: rol (seeker / employer / admin), status |
| | `seeker_profiles`, `seeker_categories` | İş axtaranın ev ünvanı, radius, dillər, boş vaxtları, maraqları |
| | `businesses` | İşçi axtaran biznes: VÖEN, loqo, təsdiq statusu |
| | `branches` | Filiallar (ünvan + xəritə nöqtəsi), hər biri təsdiqdən keçir |
| | `business_documents` | Yüklənən sənədlər (VÖEN şəhadətnaməsi, müqavilə) |
| Vakansiya | `vacancies` | Elan: maaş, ünvan, iş saatı, status, dərc/bitmə tarixi |
| | `vacancy_metro_stations` | Elanın yaxın metro stansiyaları |
| | `vacancy_questions` | Sürətli müraciət sualları |
| Axın | `approval_requests` | **Təsdiq mərkəzi**: 8 növ sorğu, AI risk balı, admin qeydi |
| | `applications`, `application_answers` | Müraciətlər və suallara cavablar |
| | `reports` | Şikayətlər |
| İstifadəçi | `saved_vacancies` | Yadda saxlananlar |
| | `search_criteria` | Kriteriyalar (bildiriş üçün saxlanmış axtarışlar) |
| | `notifications`, `devices` | Bildirişlər və push tokenləri |
| Sistem | `platform_settings` | Admin → Ayarlar (28 gün, 3 km, push limiti, AI həddi …) |
| | `banned_phrases` | Qadağan ifadələr ("avans", "depozit" …) |
| | `audit_logs` | Audit jurnalı (yalnız əlavə etmək olar, silmək/dəyişmək olmaz) |

## Əsas əlaqələr

```mermaid
erDiagram
  profiles ||--o| seeker_profiles : "iş axtaran"
  profiles ||--o| businesses : "işəgötürən (owner)"
  businesses ||--o{ branches : ""
  businesses ||--o{ business_documents : ""
  businesses ||--o{ vacancies : ""
  branches ||--o{ vacancies : ""
  vacancies ||--o{ vacancy_metro_stations : ""
  metro_stations ||--o{ vacancy_metro_stations : ""
  metro_lines ||--o{ metro_stations : ""
  vacancies ||--o{ vacancy_questions : ""
  vacancies ||--o{ applications : ""
  profiles ||--o{ applications : "seeker"
  applications ||--o{ application_answers : ""
  vacancies ||--o{ approval_requests : ""
  businesses ||--o{ approval_requests : ""
  branches ||--o{ approval_requests : ""
  vacancies ||--o{ reports : ""
  profiles ||--o{ search_criteria : ""
  profiles ||--o{ notifications : ""
  profiles ||--o{ saved_vacancies : ""
```

## Statuslar

**Vakansiya:** `draft` → `pending_review` → (`changes_requested` ↺ | `rejected`) → `scheduled` / `published` → `expired` (28 gün) | `closed` (işəgötürən bağladı) | `hidden` (admin gizlətdi)

- Qaralama (`draft`) natamam ola bilər. Təsdiqə göndərilən elanda kateqoriya, şəhər, ünvan, xəritə nöqtəsi və iş tipi mütləqdir. Bunu baza özü yoxlayır.
- Dərcdə olan elanın redaktəsi `approval_requests.payload`-da saxlanılır. Admin təsdiqləyənə qədər saytda köhnə versiya görünür.

**İşəgötürən hesabı:** qeydiyyatdan sonra `pending_approval` → admin təsdiqləyir (`active`) və ya düzəliş istəyir (`changes_requested`).

**Təsdiq sorğusu:** `pending` → `approved` | `rejected` | `changes_requested` | `cancelled`. Eyni obyekt üçün eyni növdə yalnız bir açıq sorğu ola bilər.

## Avtomatik

- Supabase Auth-da yeni istifadəçi yarananda `profiles` sətri avtomatik yaranır (`private.handle_new_user`).
- `nearest_metro_stations(lat, lng, limit)`: ünvana ən yaxın metro stansiyaları (vakansiya formunda avtomatik təklif üçün).
- Bütün `updated_at` sahələri trigger ilə yenilənir.

## Storage

| Bucket | Açıq? | Limit |
|---|---|---|
| `avatars` | bəli | 2 MB, JPG/PNG/WebP |
| `business-logos` | bəli | 2 MB, JPG/PNG/WebP |
| `business-documents` | **xeyr** | 10 MB, PDF/JPG/PNG |

## Yoxlanılmalı

- Metro stansiyalarının və şəhərlərin koordinatları **təxminidir** (±150 m). Açılışdan əvvəl Admin → Kataloqlar-da yoxlanılmalıdır.
- Kateqoriyalardan 7-si Figma-dan götürülüb, qalan 7-si təklifdir.

## Sonrakı mərhələlər üçün (hələ yoxdur)

Təcili növbələr, söhbət (sürətli müraciət), tələb xəritəsi, maaş statistikası — öz migrasiyaları ilə əlavə olunacaq.
