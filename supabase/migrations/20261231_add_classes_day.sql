-- Tambah kolom `day` ke tabel classes: indeks hari 0–6 (0 = Senin … 6 = Minggu).
-- Dipakai untuk filter halaman Jadwal (chip hari) dan kartu "Kelas hari ini".
-- Data lama di-backfill ke 0 (Senin) supaya tetap tampil.

alter table public.classes
  add column if not exists day integer not null default 0;

-- Backfill: kelas lama dianggap hari Senin sampai di-edit.
update public.classes set day = 0 where day is null or day < 0 or day > 6;

alter table public.classes
  add constraint classes_day_check check (day between 0 and 6);
