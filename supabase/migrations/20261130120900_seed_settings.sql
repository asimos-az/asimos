-- Asimos · 0010 · Seed platform settings (Admin → Ayarlar) and banned phrases
-- Values mirror the Figma "Platforma ayarları" screen.

insert into public.platform_settings (key, value, description, is_locked) values
  -- Vakansiyanın ömrü
  ('vacancy.lifetime_days',          '28',      'Dərc tarixindən sonra avtomatik silinmə müddəti (gün)', false),
  ('vacancy.expiry_warning_days',    '3',       'Bitməzdən neçə gün əvvəl işəgötürənə xəbərdarlıq', false),
  ('vacancy.extension_allowed',      'true',    'İşəgötürən müddəti uzada bilər', false),
  ('vacancy.max_extensions',         '1',       'Maksimum uzatma sayı', false),
  ('vacancy.archive_retention_days', '90',      'Silinmiş elanlar arxivdə neçə gün saxlanılır', false),
  ('vacancy.expiry_run_at',          '"23:59"', 'Gündəlik silinmə vaxtı (Asia/Baku)', false),

  -- Bildirişlər və lokasiya
  ('notifications.default_radius_m', '3000',    'Yaxınlıq radiusu (standart), metr', false),
  ('notifications.daily_push_limit', '5',       'Bir istifadəçiyə gündə maksimum push', false),
  ('notifications.quiet_hours',      '{"start": "22:00", "end": "08:00"}', 'Sakit saatlar — push göndərilmir', false),

  -- Admin təsdiqi tələb olunanlar
  ('approvals.required', '{"vacancy_new": true, "vacancy_edit": true, "vacancy_extension": true, "urgent_shift": true, "employer_account": true, "business_profile_change": true, "branch_new": true, "vacancy_questions": true}',
                                                'Bu əməliyyatlar admin təsdiqlənmədən saytda görünmür', true),
  ('approvals.employer_account_required', 'true', 'İşçi axtaran hesabı təsdiq olmadan açılmır', true),

  -- AI köməkçi
  ('ai.enabled',              'true',  'AI köməkçi aktivdir', false),
  ('ai.priority_threshold',   '50',    'Bu riskdən yuxarı sorğular növbənin başına çıxır', false),
  ('ai.auto_decide',          'false', 'AI avtomatik qərar verə bilməz — son qərar admindədir', true),
  ('ai.salary_anomaly_pct',   '60',    'Kateqoriya ortalamasından maaş fərqi (±%)', false),

  -- Limitlər
  ('limits.active_vacancies_per_branch', '20', 'Bir filial üçün maksimum aktiv elan', false),
  ('limits.urgent_shift_max_hours',      '48', 'Təcili növbə elanının maksimum müddəti (saat)', false),

  ('platform.timezone', '"Asia/Baku"', 'Platformanın saat qurşağı', true);

-- From the Figma settings screen ("avans", "qeydiyyat haqqı", "depozit" …);
-- the rest of the list is maintained by admins.
insert into public.banned_phrases (phrase) values
  ('avans'),
  ('qeydiyyat haqqı'),
  ('depozit'),
  ('ilkin ödəniş'),
  ('forma pulu'),
  ('təlim haqqı');
