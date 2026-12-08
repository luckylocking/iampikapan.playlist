-- Run this in Supabase SQL Editor before using the app.
create extension if not exists pgcrypto;

create table if not exists public.albums (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  artist text not null default '',
  cover_url text,
  created_at timestamptz not null default now()
);

create table if not exists public.tracks (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  album_id uuid not null references public.albums(id) on delete cascade,
  title text not null,
  storage_path text not null unique,
  lyrics text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.playlists (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  password_hash text not null,
  is_private boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.playlist_tracks (
  playlist_id uuid not null references public.playlists(id) on delete cascade,
  track_id uuid not null references public.tracks(id) on delete cascade,
  position integer not null default 0,
  primary key (playlist_id, track_id)
);

alter table public.albums enable row level security;
alter table public.tracks enable row level security;
alter table public.playlists enable row level security;
alter table public.playlist_tracks enable row level security;

create policy "owners manage albums" on public.albums for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy "owners manage tracks" on public.tracks for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy "owners manage playlists" on public.playlists for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy "owners manage playlist tracks" on public.playlist_tracks for all to authenticated
  using (exists(select 1 from public.playlists p where p.id = playlist_id and p.owner_id = auth.uid()))
  with check (exists(select 1 from public.playlists p where p.id = playlist_id and p.owner_id = auth.uid()));

-- Private bucket: never make this bucket public.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('private-audio', 'private-audio', false, 52428800,
  array['audio/mpeg','audio/mp4','audio/wav','audio/x-wav','audio/aac','audio/flac','audio/ogg','audio/webm'])
on conflict (id) do update set public = false;

create policy "owners upload their own audio" on storage.objects for insert to authenticated
  with check (bucket_id = 'private-audio' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "owners read their own audio" on storage.objects for select to authenticated
  using (bucket_id = 'private-audio' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "owners delete their own audio" on storage.objects for delete to authenticated
  using (bucket_id = 'private-audio' and (storage.foldername(name))[1] = auth.uid()::text);
