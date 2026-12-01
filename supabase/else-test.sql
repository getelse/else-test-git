-- Else — collecte des résultats du test du questionnaire
-- À coller dans Supabase : SQL Editor > New query > Run.
-- Le script peut être relancé sans risque.

-- 1. La table : un envoi = une ligne. La page ne fait qu'ajouter des lignes.
create table if not exists public.test_events (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  run_id      uuid not null,                                   -- un parcours (identifiant aléatoire, sans lien avec une personne)
  kind        text not null check (kind in ('start','progress','done')),
  step        text not null check (char_length(step) <= 20),   -- écran atteint au moment de l'envoi
  payload     jsonb not null check (pg_column_size(payload) < 30000)
);

create index if not exists test_events_run_idx on public.test_events (run_id, created_at);

-- 2. Sécurité : la clé publique peut ajouter une ligne, rien d'autre (ni lire, ni modifier, ni supprimer).
alter table public.test_events enable row level security;

revoke all on public.test_events from anon, authenticated;
grant insert on public.test_events to anon;

drop policy if exists "ajout anonyme" on public.test_events;
create policy "ajout anonyme" on public.test_events
  for insert to anon
  with check (true);

-- 3. Une vue pour lire les résultats : une ligne par parcours, le dernier envoi reçu.
--    Visible de toi seul, dans le tableau de bord (Table Editor > test_resume).
drop view if exists public.test_resume;
create view public.test_resume
with (security_invoker = true) as
select distinct on (run_id)
  run_id,
  created_at                                            as dernier_envoi,
  (kind = 'done')                                       as termine,
  step                                                  as dernier_ecran,
  payload->'profil'->>'genre'                           as genre,
  payload->'profil'->>'apps'                            as applications,
  round((payload->>'actif_ms')::numeric / 60000, 1)     as minutes,
  (payload->>'retours')::int                            as retours_en_arriere,
  payload->'fb'->>'ecrit'                               as reponses_ecrites,
  payload->'fb'->>'arret'                               as envie_d_arreter,
  payload->'fb'->>'duree'                               as duree_ressentie,
  payload->'fb'->>'note'                                as remarque,
  (payload->>'ecran')::int                              as largeur_ecran,
  payload->>'resume'                                    as resume
from public.test_events
order by run_id, created_at desc;

revoke all on public.test_resume from anon, authenticated;
