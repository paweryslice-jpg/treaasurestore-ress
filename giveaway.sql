-- Ganti EMAIL_ADMIN_KAMU (ada 2 tempat) dengan email login admin, huruf kecil.
create table if not exists public.giveaway (
  id bigint generated always as identity primary key,
  nama text not null,
  wa text not null unique,
  kode text not null unique,
  hadiah text,
  dibuat timestamptz not null default now()
);

alter table public.giveaway enable row level security;

drop policy if exists "admin kelola giveaway" on public.giveaway;
create policy "admin kelola giveaway" on public.giveaway
for all to authenticated
using ((auth.jwt() ->> 'email') = 'EMAIL_ADMIN_KAMU')
with check ((auth.jwt() ->> 'email') = 'EMAIL_ADMIN_KAMU');

-- Pendaftaran publik hanya lewat fungsi ini, jadi daftar peserta tidak bisa dibaca orang lain.
create or replace function public.daftar_giveaway(p_nama text, p_wa text)
returns text language plpgsql security definer set search_path = public as $$
declare
  hasil text;
  lama public.giveaway%rowtype;
begin
  p_nama := trim(p_nama);
  if length(p_nama) not between 1 and 30 or p_wa !~ '^08[0-9]{7,12}$' then
    raise exception 'Nama atau nomor WA tidak valid';
  end if;
  select * into lama from public.giveaway where wa = p_wa;
  if found then
    if lower(lama.nama) = lower(p_nama) then return lama.kode; end if;
    raise exception 'Nomor WA ini sudah terdaftar';
  end if;
  hasil := 'TS-' || upper(substr(md5(random()::text || p_wa), 1, 6));
  insert into public.giveaway (nama, wa, kode) values (p_nama, p_wa, hasil);
  return hasil;
end $$;

revoke all on function public.daftar_giveaway(text, text) from public;
grant execute on function public.daftar_giveaway(text, text) to anon, authenticated;
