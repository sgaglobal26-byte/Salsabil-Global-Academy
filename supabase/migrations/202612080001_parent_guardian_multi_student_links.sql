-- Parent/guardian account linking: many-to-many links with database-side Admin checks.
-- Existing student_guardians(student_id,user_id) already supports multiple guardians per student
-- and multiple students per guardian. This migration adds a validated Admin RPC.
create or replace function public.sga_admin_link_guardian(
  p_user_id uuid,
  p_student_ids uuid[],
  p_relationship text default 'guardian',
  p_is_primary boolean default false
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
  v_requested integer;
  v_parent boolean;
begin
  if auth.uid() is null or not public.sga_is_admin() then
    raise exception 'শুধু অনুমোদিত Admin অভিভাবক সংযুক্ত করতে পারবেন' using errcode = '42501';
  end if;
  if p_user_id is null or coalesce(array_length(p_student_ids, 1), 0) = 0
     or array_length(p_student_ids, 1) > 20 then
    raise exception 'এক থেকে ২০ জন শিক্ষার্থী নির্বাচন করুন' using errcode = '22023';
  end if;
  if p_relationship is null or length(btrim(p_relationship)) = 0 or length(p_relationship) > 40 then
    raise exception 'সম্পর্কের তথ্য সঠিক নয়' using errcode = '22023';
  end if;
  select exists (
    select 1 from public.user_roles
    where user_id = p_user_id and role = 'parent'::public.sga_role
  ) into v_parent;
  if not v_parent then
    raise exception 'নির্বাচিত অ্যাকাউন্টটি অভিভাবক অ্যাকাউন্ট নয়' using errcode = '22023';
  end if;
  select count(distinct s.id) into v_count
  from public.students s
  where s.id = any(p_student_ids) and s.status = 'active';
  select count(distinct x) into v_requested from unnest(p_student_ids) as x;
  if v_count <> v_requested then
    raise exception 'এক বা একাধিক শিক্ষার্থী পাওয়া যায়নি অথবা সক্রিয় নয়' using errcode = '22023';
  end if;

  insert into public.student_guardians(student_id,user_id,relationship,is_primary)
  select distinct x, p_user_id, btrim(p_relationship), p_is_primary
  from unnest(p_student_ids) as x
  on conflict (student_id,user_id) do update
    set relationship = excluded.relationship,
        is_primary = public.student_guardians.is_primary or excluded.is_primary;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

revoke all on function public.sga_admin_link_guardian(uuid,uuid[],text,boolean) from public, anon;
grant execute on function public.sga_admin_link_guardian(uuid,uuid[],text,boolean) to authenticated;

comment on function public.sga_admin_link_guardian(uuid,uuid[],text,boolean) is
'Admin-only helper to link one parent account with multiple active students. Each student may have multiple guardian accounts.';
