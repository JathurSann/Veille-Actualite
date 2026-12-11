-- Rappel du test : abonnements push + clés d'envoi (les clés réelles sont dans la base, pas ici)
create table if not exists public.push_subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  endpoint text not null unique, p256dh text not null, auth text not null,
  created_at timestamptz not null default now()
);
alter table public.push_subscriptions enable row level security;
-- policies : select / insert / update / delete limitées à user_id = auth.uid()
create table if not exists public.push_keys (cle text primary key, valeur text not null);
alter table public.push_keys enable row level security;   -- aucune règle : lisible uniquement par la fonction « notifier »
