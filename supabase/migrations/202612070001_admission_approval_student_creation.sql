-- Salsabil Global Academy: atomic admission approval and student creation
-- Apply after 202611300001_student_code_generation.sql.
create or replace function public.sga_approve_admission(p_application_id uuid)
returns table(student_id uuid, student_code text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_application public.admission_applications%rowtype;
  v_student_id uuid;
  v_student_code text;
begin
  if auth.uid() is null or not public.sga_is_admin() then
    raise exception 'শুধু অনুমোদিত Admin আবেদন অনুমোদন করতে পারবেন'
      using errcode = '42501';
  end if;

  select * into v_application
  from public.admission_applications
  where id = p_application_id
  for update;

  if not found then
    raise exception 'ভর্তি আবেদন পাওয়া যায়নি' using errcode = 'P0002';
  end if;

  if v_application.status = 'approved' then
    raise exception 'এই আবেদনটি ইতিমধ্যে অনুমোদিত হয়েছে' using errcode = '23505';
  end if;

  if v_application.status = 'rejected' then
    raise exception 'প্রত্যাখ্যাত আবেদন সরাসরি অনুমোদন করা যাবে না' using errcode = '22023';
  end if;

  insert into public.students as new_student (
    full_name, date_of_birth, class_id, status, admission_date
  ) values (
    v_application.student_name,
    v_application.date_of_birth,
    v_application.applying_class_id,
    'active',
    current_date
  )
  returning new_student.id, new_student.student_code
  into v_student_id, v_student_code;

  update public.admission_applications
  set status = 'approved',
      reviewed_by = auth.uid(),
      reviewed_at = now()
  where id = p_application_id;

  return query select v_student_id, v_student_code;
end;
$$;

revoke all on function public.sga_approve_admission(uuid) from public, anon;
grant execute on function public.sga_approve_admission(uuid) to authenticated;
