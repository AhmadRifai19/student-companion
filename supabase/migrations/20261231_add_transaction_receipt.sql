-- Kolom receipt_url: URL foto bukti transaksi yang diunggah ke Supabase Storage.
alter table public.transactions
  add column if not exists receipt_url text;

-- Bucket publik "receipts" untuk gambar bukti transaksi.
insert into storage.buckets (id, name, public)
values ('receipts', 'receipts', true)
on conflict (id) do update set public = true;

-- Kebijakan RLS bucket "receipts" (aplikasi tanpa login / anon key).
drop policy if exists "receipts_public_select" on storage.objects;
create policy "receipts_public_select" on storage.objects
  for select using (bucket_id = 'receipts');

drop policy if exists "receipts_public_insert" on storage.objects;
create policy "receipts_public_insert" on storage.objects
  for insert with check (bucket_id = 'receipts');

drop policy if exists "receipts_public_update" on storage.objects;
create policy "receipts_public_update" on storage.objects
  for update using (bucket_id = 'receipts') with check (bucket_id = 'receipts');

drop policy if exists "receipts_public_delete" on storage.objects;
create policy "receipts_public_delete" on storage.objects
  for delete using (bucket_id = 'receipts');