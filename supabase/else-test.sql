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

-- 4. Seconde salve (à partir du 05/12/2026) : une table à part, même forme, mêmes droits.
--    Les réponses écrites validées y arrivent avec leur texte (payload->'ecrits'->…->>'txt'), sans nom.
create table if not exists public.test_events_2 (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  run_id      uuid not null,
  kind        text not null check (kind in ('start','progress','done')),
  step        text not null check (char_length(step) <= 20),
  payload     jsonb not null check (pg_column_size(payload) < 30000)
);
create index if not exists test_events_2_run_idx on public.test_events_2 (run_id, created_at);

alter table public.test_events_2 enable row level security;
revoke all on public.test_events_2 from anon, authenticated;
grant insert on public.test_events_2 to anon;

drop policy if exists "ajout anonyme" on public.test_events_2;
create policy "ajout anonyme" on public.test_events_2
  for insert to anon
  with check (true);

drop view if exists public.test_resume_2;
create view public.test_resume_2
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
  payload->'fb'->>'bout'                                as irait_au_bout,
  payload->'fb'->>'pese'                                as a_le_plus_pese,
  payload->'fb'->>'choix'                               as choix_deux_phrases,
  payload->'fb'->>'glisse'                              as reponse_glissee,
  payload->'fb'->>'dix'                                 as dix_phrases,
  payload->'fb'->>'note'                                as remarque,
  payload->'court'                                      as coup_de_pouce,
  payload->'ecrits'                                     as ecrits,
  (payload->>'ecran')::int                              as largeur_ecran,
  payload->>'resume'                                    as resume
from public.test_events_2
order by run_id, created_at desc;

revoke all on public.test_resume_2 from anon, authenticated;

-- 5. Supprimer les textes des réponses écrites, 30 jours après la fin de la seconde salve.
--    Les longueurs (c) et tout le reste sont conservés.
-- update public.test_events_2 e
--    set payload = jsonb_set(e.payload, '{ecrits}',
--          coalesce((select jsonb_object_agg(k, v - 'txt') from jsonb_each(e.payload->'ecrits') as x(k, v)), '{}'::jsonb))
--  where e.payload ? 'ecrits';

-- ─────────────────────────────────────────────────────────────────────────────
-- Clôture du test (10/12/2026) : plus aucun ajout possible depuis la page publique.
-- Appliqué au projet « else-test » le 10/12/2026 (migration cloture_test_questionnaire).
-- ─────────────────────────────────────────────────────────────────────────────
drop policy if exists "ajout anonyme" on public.test_events;
drop policy if exists "ajout anonyme" on public.test_events_2;
revoke insert on public.test_events from anon;
revoke insert on public.test_events_2 from anon;
