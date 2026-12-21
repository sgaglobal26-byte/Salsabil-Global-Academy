-- Public admission submission: narrow RPC only, no public table read access.
-- Apply after 202611120001_initial_school_management.sql.
create or replace function public.sga_submit_admission(
  p_student_name text,
  p_date_of_birth date,
  p_applying_class_id uuid,
  p_guardian_name text,
  p_guardian_phone text,
  p_address text default null,
  p_previous_institution text default null
)
returns table(application_number text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_student text := trim(coalesce(p_student_name, ''));
  v_guardian text := trim(coalesce(p_guardian_name, ''));
  v_phone text := regexp_replace(coalesce(p_guardian_phone, ''), '[^0-9+]', '', 'g');
  v_address text := nullif(trim(coalesce(p_address, '')), '');
  v_previous text := nullif(trim(coalesce(p_previous_institution, '')), '');
  v_application_number text;
  v_today_count integer;
begin
  if length(v_student) < 2 or length(v_student) > 120 then
    raise exception 'শিক্ষার্থীর নাম ২ থেকে ১২০ অক্ষরের মধ্যে দিন' using errcode = '22023';
  end if;
  if length(v_guardian) < 2 or length(v_guardian) > 120 then
    raise exception 'অভিভাবকের নাম ২ থেকে ১২০ অক্ষরের মধ্যে দিন' using errcode = '22023';
  end if;
  if v_phone !~ '^(\+?8801[3-9][0-9]{8}|01[3-9][0-9]{8})$' then
    raise exception 'সঠিক বাংলাদেশি মোবাইল নম্বর দিন' using errcode = '22023';
  end if;
  if p_date_of_birth is not null and (p_date_of_birth > current_date or p_date_of_birth < date '1990-01-01') then
    raise exception 'জন্মতারিখ যাচাই করুন' using errcode = '22023';
  end if;
  if v_address is not null and length(v_address) > 500 then
    raise exception 'ঠিকানা ৫০০ অক্ষরের মধ্যে রাখুন' using errcode = '22023';
  end if;
  if v_previous is not null and length(v_previous) > 200 then
    raise exception 'পূর্ববর্তী প্রতিষ্ঠানের নাম ২০০ অক্ষরের মধ্যে রাখুন' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.academic_classes
    where id = p_applying_class_id and is_active = true
  ) then
    raise exception 'নির্বাচিত শ্রেণি পাওয়া যায়নি' using errcode = '22023';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(v_phone, 0));
  select count(*) into v_today_count
  from public.admission_applications
  where regexp_replace(guardian_phone, '[^0-9+]', '', 'g') = v_phone
    and created_at >= date_trunc('day', now());
  if v_today_count >= 3 then
    raise exception 'এই মোবাইল নম্বর থেকে আজ সর্বোচ্চ ৩টি আবেদন করা যাবে' using errcode = '22023';
  end if;

  v_application_number := 'SGA-' || to_char(now(), 'YYMMDD') || '-' ||
    upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));

  insert into public.admission_applications (
    application_number, student_name, date_of_birth, applying_class_id,
    guardian_name, guardian_phone, address, previous_institution
  ) values (
    v_application_number, v_student, p_date_of_birth, p_applying_class_id,
    v_guardian, v_phone, v_address, v_previous
  );

  return query select v_application_number;
end;
$$;

revoke all on function public.sga_submit_admission(text, date, uuid, text, text, text, text) from public;
grant execute on function public.sga_submit_admission(text, date, uuid, text, text, text, text) to anon, authenticated;

comment on function public.sga_submit_admission(text, date, uuid, text, text, text, text) is
'Public admission intake with field validation and per-phone daily throttling; does not grant public access to application records.';

-- Only active class names are public; student/application records remain private.
drop policy if exists "active_classes_public_read" on public.academic_classes;
create policy "active_classes_public_read" on public.academic_classes
for select to anon using (is_active = true);
