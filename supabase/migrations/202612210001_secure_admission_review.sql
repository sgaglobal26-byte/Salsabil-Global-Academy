-- Salsabil Global Academy: secure, validated admission review updates.
-- Apply after the admission approval migrations.
create or replace function public.sga_review_admission(
  p_application_id uuid,
  p_status text,
  p_admin_note text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text := lower(trim(coalesce(p_status, '')));
  v_note text := nullif(trim(coalesce(p_admin_note, '')), '');
begin
  if auth.uid() is null or not public.sga_is_admin() then
    raise exception 'শুধু অনুমোদিত Admin আবেদন পর্যালোচনা করতে পারবেন'
      using errcode = '42501';
  end if;

  if v_status not in ('pending', 'under_review', 'rejected') then
    raise exception 'আবেদনের অবস্থা সঠিক নয়'
      using errcode = '22023';
  end if;

  if length(coalesce(v_note, '')) > 2000 then
    raise exception 'পর্যালোচনা নোট ২০০০ অক্ষরের মধ্যে রাখুন'
      using errcode = '22023';
  end if;

  update public.admission_applications
  set status = v_status,
      admin_note = v_note,
      reviewed_by = auth.uid(),
      reviewed_at = now()
  where id = p_application_id
    and status <> 'approved';

  if not found then
    if exists (
      select 1 from public.admission_applications
      where id = p_application_id and status = 'approved'
    ) then
      raise exception 'অনুমোদিত আবেদন পরিবর্তন করা যাবে না'
        using errcode = '22023';
    end if;
    raise exception 'ভর্তি আবেদন পাওয়া যায়নি'
      using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.sga_review_admission(uuid, text, text) from public, anon;
grant execute on function public.sga_review_admission(uuid, text, text) to authenticated;

comment on function public.sga_review_admission(uuid, text, text) is
'Admin-only validated admission review; approved records must use sga_approve_admission.';
