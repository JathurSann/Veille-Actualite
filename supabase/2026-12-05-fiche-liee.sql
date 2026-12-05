-- Refonte : renvoie la fiche liée à chaque question (pour remettre « à relire » les fiches des erreurs).
create or replace function public.repondre_question(p_test uuid, p_question uuid, p_choix integer)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare
  uid uuid := auth.uid();
  r record;
begin
  if uid is null then raise exception 'Connexion requise'; end if;
  if not exists (select 1 from public.tests where id = p_test and user_id = uid and finished_at is null) then
    raise exception 'Test introuvable ou terminé';
  end if;
  select tq.* into r from public.test_questions tq where tq.test_id = p_test and tq.question_id = p_question;
  if not found then raise exception 'Question introuvable'; end if;
  if r.reponse is null then
    update public.test_questions set reponse = p_choix
     where test_id = p_test and question_id = p_question and reponse is null;
    r.reponse := p_choix;
  end if;
  return jsonb_build_object('juste', r.reponse = r.bonne, 'reponse', r.reponse, 'bonne', r.bonne, 'explication', r.explication,
    'fiche_id', (select q.fiche_id from public.questions q where q.id = p_question));
end $function$;

create or replace function public.soumettre_test(p_test uuid, p_reponses jsonb default null)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare
  uid uuid := auth.uid();
  t record;
  sc int;
begin
  if uid is null then raise exception 'Connexion requise'; end if;
  select * into t from public.tests where id = p_test and user_id = uid;
  if not found then raise exception 'Test introuvable'; end if;
  if t.finished_at is null then
    if p_reponses is not null then
      update public.test_questions tq
         set reponse = (p_reponses ->> tq.question_id::text)::int
       where tq.test_id = p_test and tq.reponse is null and p_reponses ? tq.question_id::text;
    end if;
    select count(*) into sc from public.test_questions where test_id = p_test and reponse = bonne;
    update public.tests set score = sc, finished_at = now() where id = p_test;
  end if;
  return jsonb_build_object(
    'score', (select score from public.tests where id = p_test),
    'total', t.total,
    'detail', (select jsonb_agg(jsonb_build_object('enonce', tq.enonce, 'choix', tq.choix, 'bonne', tq.bonne,
                 'reponse', tq.reponse, 'explication', tq.explication, 'difficulte', tq.difficulte,
                 'fiche_id', q.fiche_id) order by tq.position)
               from public.test_questions tq left join public.questions q on q.id = tq.question_id
              where tq.test_id = p_test));
end $function$;
