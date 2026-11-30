-- Generate unique student IDs in the database, not in the browser.
-- Existing student codes remain unchanged. Blank IDs on new inserts become
-- SGA-YYYY-NNNNNN using a sequence that is safe for concurrent inserts.

create sequence if not exists public.students_student_code_seq
  as bigint
  minvalue 1
  start with 1
  increment by 1
  no cycle;

-- Seed the sequence once from any previously generated IDs. Do not reset a
-- sequence that has already been used; rerunning this migration is safe.
do $$
declare
  v_last_value bigint;
  v_is_called boolean;
  v_existing_max bigint;
begin
  select last_value, is_called
    into v_last_value, v_is_called
  from public.students_student_code_seq;

  if v_last_value = 1 and not v_is_called then
    select coalesce(
      max((pg_catalog.regexp_match(student_code, '^SGA-[0-9]{4}-([0-9]{6})$'))[1]::bigint),
      0
    )
      into v_existing_max
    from public.students
    where student_code ~ '^SGA-[0-9]{4}-[0-9]{6}$';

    perform pg_catalog.setval(
      'public.students_student_code_seq'::regclass,
      v_existing_max + 1,
      false
    );
  end if;
end;
$$;

create or replace function public.sga_assign_student_code()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.student_code is null or pg_catalog.btrim(new.student_code) = '' then
    new.student_code :=
      'SGA-' ||
      pg_catalog.to_char(pg_catalog.now() at time zone 'Asia/Dhaka', 'YYYY') ||
      '-' ||
      pg_catalog.lpad(
        pg_catalog.nextval('public.students_student_code_seq'::regclass)::text,
        6,
        '0'
      );
  end if;

  return new;
end;
$$;

revoke all on sequence public.students_student_code_seq from public, anon, authenticated;
revoke all on function public.sga_assign_student_code() from public, anon, authenticated;

drop trigger if exists sga_students_assign_code on public.students;
create trigger sga_students_assign_code
before insert on public.students
for each row
execute function public.sga_assign_student_code();

comment on sequence public.students_student_code_seq is
  'Internal sequence for unique Salsabil Global Academy student IDs.';
comment on function public.sga_assign_student_code() is
  'Assigns SGA-YYYY-NNNNNN when a new student row has no student_code.';
