# Asimos — Vakansiya platforması

Yaxınlıqdakı işləri tapmaq və işçi axtarmaq üçün platforma. Rollar: qonaq, iş axtaran, işçi axtaran (biznes), admin.
Əsas qayda: heç bir elan və dəyişiklik admin təsdiqi olmadan dərc olunmur.

## Struktur

| Qovluq | Nə | Texnologiya | Hostinq |
|---|---|---|---|
| `frontend/` | Web sayt + admin panel (`/admin`) | Next.js | Vercel |
| `backend/` | API, cron və fon işləri | NestJS (Node.js) | Render |
| `mobile/` | Mobil tətbiq (sonrakı mərhələ) | React Native (Expo) | App Store / Google Play |
| `supabase/` | DB migrasiyaları, RLS, seed data | Supabase (Postgres + PostGIS) | Supabase |
| `docs/` | Sxem, API müqaviləsi, qərarlar | — | — |

## Dizayn

Figma: "Asimos — Vakansiya Platforması" (Design System, Desktop/Tablet/Mobile, Admin).

## Mərhələlər

1. DB sxemi
2. API müqaviləsi
3. Layihə skeletləri (frontend, backend)
4. Design System komponentləri
5. MVP ekranları: kəşf, qeydiyyat/giriş, vakansiya yarat, admin təsdiq mərkəzi
6. Kabinetlər, bildirişlər
7. Ağıllı funksiyalar
8. Mobil tətbiq
