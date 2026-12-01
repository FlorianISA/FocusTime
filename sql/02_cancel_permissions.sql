-- Mise à jour des bases existantes : désinscription réservée à l'auteur ou à un administrateur.
begin;
create or replace function public.ft2_cancel(p_actor text,p_assignment bigint)
returns void language plpgsql set search_path='' as $$
declare sid bigint; s public.ft2_sessions; assignment public.ft2_assignments; is_teacher boolean; is_admin boolean;
begin
 select session_id into sid from public.ft2_assignments where id=p_assignment;
 select * into s from public.ft2_sessions where id=sid for update;
 if not found or s.status<>'open' or now()<s.opens_at or now()>=s.closes_at then raise exception 'Les inscriptions sont fermées.'; end if;
 select * into assignment from public.ft2_assignments where id=p_assignment;
 select exists(select 1 from public.ft2_people where email=lower(trim(p_actor)) and degree=4) into is_teacher;
 select exists(select 1 from public.ft2_people where email=lower(trim(p_actor)) and degree=4 and ft2_people.is_admin) into is_admin;
 if not coalesce(
  is_admin
  or (is_teacher and assignment.source='teacher' and assignment.created_by=lower(trim(p_actor)))
  or (not is_teacher and s.allow_student_enrollment and assignment.source='student'
      and assignment.email=lower(trim(p_actor)) and assignment.created_by=lower(trim(p_actor))),
  false
 ) then
  if is_teacher then
   raise exception 'Vous ne pouvez annuler que les inscriptions que vous avez créées.';
  end if;
  raise exception 'Vous ne pouvez annuler que votre propre inscription personnelle.';
 end if;
 delete from public.ft2_assignments where id=p_assignment;
end $$;
revoke all on function public.ft2_cancel(text,bigint) from public,anon,authenticated;
grant execute on function public.ft2_cancel(text,bigint) to service_role;
commit;
