-- 002_user_public_keys.sql
-- Chiffrement de bout en bout de la messagerie BelAfrica.
-- On ne stocke QUE la clé publique. La clé privée reste sur l'appareil du joueur
-- et n'est jamais transmise au serveur.

create table if not exists public.user_public_keys (
  user_id    uuid primary key references public.users(id) on delete cascade,
  public_key text not null,
  algorithm  text not null default 'ECDH-P256',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.user_public_keys is
  'Clés publiques ECDH P-256 des appareils, utilisées pour chiffrer les messages de bout en bout.';

alter table public.user_public_keys enable row level security;

-- Lecture : un utilisateur authentifié peut lire la clé publique d'un pair,
-- c'est nécessaire pour lui écrire. Aucune donnée sensible n'y figure.
drop policy if exists "public keys readable by authenticated" on public.user_public_keys;
create policy "public keys readable by authenticated"
  on public.user_public_keys for select
  to authenticated
  using (true);

-- Écriture : chacun ne gère que sa propre clé.
drop policy if exists "own public key insert" on public.user_public_keys;
create policy "own public key insert"
  on public.user_public_keys for insert
  to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "own public key update" on public.user_public_keys;
create policy "own public key update"
  on public.user_public_keys for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create index if not exists user_public_keys_updated_at_idx
  on public.user_public_keys (updated_at desc);
