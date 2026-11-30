# Asimos — iş vəziyyəti

Son yenilənmə: 2026-11-30

## Hazırdır

- **DB sxemi:** 10 migrasiya `supabase/migrations/` qovluğunda, sənəd [db-schema.md](db-schema.md).
- **Supabase layihələri**
  - `asimos-dev` = `ezxuhiojzmjvboqwvmmc` (eu-west-2). Migrasiyalar tətbiq olunub və tarixçədə görünür.
  - `asimos-prod` = `sbqyhykyyghstupqyawf` (eu-north-1). Sxem SQL Editor vasitəsilə tətbiq olunub, ona görə Migrations tarixçəsi BOŞDUR. Seed data dev ilə eynidir.
- **Backend:** NestJS, `backend/` qovluğunda, Render-də işləyir.
  - Servis `asimos-api`, region Frankfurt. Build: `npm ci --include=dev && npm run build`. Start: `npm run start:prod`.
  - Env dəyişənləri: NODE_ENV, SUPABASE_URL, SUPABASE_SECRET_KEY, DATABASE_URL (prod transaction pooler, `aws-0-eu-north-1:6543`), `CORS_ORIGINS=https://asimos.az,https://www.asimos.az`.
  - https://api.asimos.az/health və `/api/v1/public/catalogs` işləyir.
- **DNS (Cloudflare, `asimos.az` zonası, bütün qeydlər "DNS only")**
  - `asimos.az` A → 76.76.21.21 (Vercel), `www` CNAME → cname.vercel-dns.com
  - `api` CNAME → asimos-api.onrender.com
  - `admin` CNAME → asimos-admin.onrender.com (köhnə servis, soruşmadan toxunma)
  - Resend: DKIM `resend._domainkey.mail`, SPF `send.mail`, MX `send.mail` → feedback-smtp.ap-northeast-1.amazonses.com (prioritet 10), DMARC `_dmarc` = `v=DMARC1; p=none;`
- **Resend:** `mail.asimos.az` domeni **Verified**-dir (Tokyo regionu). "Resend Forge" aktivləşdirilməyib.
- **Claude connector-ları:** Cloudflare (asimos.org@gmail.com, oxuma və yazma), Supabase, Figma, Render. Vercel yenidən avtorizasiya tələb edir.

## Harada qalmışıq

**Supabase Auth → Emails → SMTP Settings** bölməsində Resend SMTP qurulur:

| Xana | Dəyər |
|---|---|
| Sender email | `no-reply@mail.asimos.az` |
| Sender name | `Asimos` |
| Host | `smtp.resend.com` |
| Port | `465` |
| Username | `resend` |
| Password | Resend API açarı (Sending access, `mail.asimos.az` domeni üçün) |

Saxlayanda "Unable to reach the server" xətası çıxdı. Layihələr işləkdir, ona görə xəta şəbəkə/brauzer tərəfdəndir. Yenidən cəhd etmək lazımdır.
Bu ayarlar **hər iki** layihədə (dev və prod) edilməlidir.

## Növbəti addımlar

1. SMTP-ni dev və prod layihələrində saxlamaq. Sonra Auth → Emails → Templates bölməsində OTP şablonu: məktubda kod olmalıdır (`{{ .Token }}`), yalnız link yox. Qeydiyyat məktubu ilə test etmək.
2. Lokal `backend/.env`: `.env.example`-dan köçürmək, sonra `SUPABASE_SECRET_KEY` və `DATABASE_URL` (asimos-dev) dəyərlərini doldurmaq. Hər kompüterdə ayrıca edilir, çünki bu fayl git-də yoxdur.
3. Frontend: Next.js skeleti `frontend/` qovluğunda, Vercel-ə yerləşdirmək, `asimos.az` və `www` domenlərini bağlamaq (DNS artıq Vercel-ə yönəlib).
4. Supabase Auth URL ayarları: Site URL `https://asimos.az` (frontend hazır olanda).
5. Figma-dan Design System, sonra MVP ekranları: kəşf, OTP ilə qeydiyyat və giriş, vakansiya yarat, admin təsdiq mərkəzi. Sonra API müqaviləsi və backend endpoint-ləri.

## İstinadlar

- Figma fayl açarı `WpE6QC3Yr5bXcFw8alJ9rF`. Səhifələr: 01 Design System (0:1), 02 Desktop (2:74: bütün axınlar, tablet/mobil variantları, admin), 03 Mobile (2:75).
- Cloudflare zone id: `c4a5f6da7a3e50f900fac4214824c760`.
