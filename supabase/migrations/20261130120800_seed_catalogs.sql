-- Asimos · 0009 · Seed catalogs: cities, Baku metro (3 lines · 27 stations), categories
--
-- NOTE: coordinates are approximate (±150 m) and should be verified/adjusted
-- by an admin in Admin → Kataloqlar before launch. Categories: the first 7
-- come from the Figma admin screen; the rest are initial suggestions.

insert into public.cities (name, slug, has_metro, location, sort_order) values
  ('Bakı',       'baki',       true,  'SRID=4326;POINT(49.8671 40.4093)', 1),
  ('Sumqayıt',   'sumqayit',   false, 'SRID=4326;POINT(49.6686 40.5897)', 2),
  ('Xırdalan',   'xirdalan',   false, 'SRID=4326;POINT(49.7553 40.4481)', 3),
  ('Gəncə',      'gence',      false, 'SRID=4326;POINT(46.3606 40.6828)', 4),
  ('Mingəçevir', 'mingecevir', false, 'SRID=4326;POINT(47.0489 40.7703)', 5),
  ('Şirvan',     'sirvan',     false, 'SRID=4326;POINT(48.9203 39.9317)', 6),
  ('Lənkəran',   'lenkeran',   false, 'SRID=4326;POINT(48.8506 38.7543)', 7),
  ('Şəki',       'seki',       false, 'SRID=4326;POINT(47.1706 41.1919)', 8),
  ('Naxçıvan',   'naxcivan',   false, 'SRID=4326;POINT(45.4122 39.2089)', 9),
  ('Yevlax',     'yevlax',     false, 'SRID=4326;POINT(47.1500 40.6172)', 10),
  ('Quba',       'quba',       false, 'SRID=4326;POINT(48.5133 41.3611)', 11),
  ('Şamaxı',     'samaxi',     false, 'SRID=4326;POINT(48.6364 40.6314)', 12),
  ('Qəbələ',     'qebele',     false, 'SRID=4326;POINT(47.8458 40.9814)', 13),
  ('Masallı',    'masalli',    false, 'SRID=4326;POINT(48.6650 39.0342)', 14),
  ('Zaqatala',   'zaqatala',   false, 'SRID=4326;POINT(46.6433 41.6336)', 15);

insert into public.metro_lines (city_id, code, name, color, sort_order)
select c.id, v.code, v.name, v.color, v.sort_order
from public.cities c
cross join (values
  ('red',    'Qırmızı xətt',   '#DC2626', 1),
  ('green',  'Yaşıl xətt',     '#16A34A', 2),
  ('purple', 'Bənövşəyi xətt', '#7C3AED', 3)
) as v (code, name, color, sort_order)
where c.slug = 'baki';

insert into public.metro_stations (line_id, name, location, sort_order)
select l.id, v.name, extensions.st_setsrid(extensions.st_makepoint(v.lng, v.lat), 4326)::extensions.geography, v.sort_order
from (values
  -- Qırmızı xətt · 13
  ('red', 'İçərişəhər',        40.3659, 49.8317,  1),
  ('red', 'Sahil',             40.3717, 49.8443,  2),
  ('red', '28 May',            40.3797, 49.8486,  3),
  ('red', 'Gənclik',           40.4006, 49.8515,  4),
  ('red', 'Nəriman Nərimanov', 40.4029, 49.8706,  5),
  ('red', 'Bakmil',            40.4144, 49.8789,  6),
  ('red', 'Ulduz',             40.4149, 49.8915,  7),
  ('red', 'Koroğlu',           40.4209, 49.9182,  8),
  ('red', 'Qara Qarayev',      40.4174, 49.9339,  9),
  ('red', 'Neftçilər',         40.4106, 49.9431, 10),
  ('red', 'Xalqlar Dostluğu',  40.3976, 49.9523, 11),
  ('red', 'Əhmədli',           40.3851, 49.9545, 12),
  ('red', 'Həzi Aslanov',      40.3729, 49.9530, 13),
  -- Yaşıl xətt · 10
  ('green', 'Dərnəgül',          40.4251, 49.8611,  1),
  ('green', 'Azadlıq prospekti', 40.4258, 49.8424,  2),
  ('green', 'Nəsimi',            40.4243, 49.8243,  3),
  ('green', 'Memar Əcəmi',       40.4113, 49.8143,  4),
  ('green', '20 Yanvar',         40.4040, 49.8085,  5),
  ('green', 'İnşaatçılar',       40.3916, 49.8030,  6),
  ('green', 'Elmlər Akademiyası',40.3753, 49.8153,  7),
  ('green', 'Nizami',            40.3795, 49.8301,  8),
  ('green', 'Cəfər Cabbarlı',    40.3797, 49.8494,  9),
  ('green', 'Xətai',             40.3833, 49.8717, 10),
  -- Bənövşəyi xətt · 4
  ('purple', 'Xocəsən',       40.4195, 49.7790, 1),
  ('purple', 'Avtovağzal',    40.4215, 49.7950, 2),
  ('purple', 'Memar Əcəmi-2', 40.4120, 49.8130, 3),
  ('purple', '8 Noyabr',      40.4020, 49.8200, 4)
) as v (line_code, name, lat, lng, sort_order)
join public.metro_lines l on l.code = v.line_code;

insert into public.categories (name, slug, sort_order, is_visible) values
  ('Satış və ticarət',     'satis-ve-ticaret',     1, true),
  ('Kuryer və çatdırılma', 'kuryer',     2, true),
  ('İaşə və restoran',     'iase-restoran',    3, true),
  ('Anbar və logistika',   'anbar-logistika',       4, true),
  ('Ofis və inzibati',     'ofis', 5, true),
  ('Gözəllik və baxım',    'gozellik',  6, true),
  ('Tikinti və təmir',     'tikinti',    7, false),
  ('Müştəri xidməti',      'musteri-xidmeti',     8, true),
  ('Təmizlik',             'temizlik',      9, true),
  ('Sürücü və nəqliyyat',  'surucu-neqliyyat',    10, true),
  ('Mühafizə',             'muhafize', 11, true),
  ('Tibb və aptek',        'tibb-aptek',    12, true),
  ('Təhsil və uşaq baxımı','tehsil',     13, true),
  ('Digər',                'diger',     14, true);
