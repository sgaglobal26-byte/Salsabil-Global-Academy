create table if not exists public.sga_sms_logs (
  id uuid primary key default gen_random_uuid(),
  recipient text not null,
  purpose text not null check (purpose in ('admission','fee_receipt','fee_reminder','notice')),
  provider text not null default 'qolek',
  provider_message_id text,
  status text not null default 'queued' check (status in ('queued','failed','unknown')),
  message_length integer not null default 0,
  error_code text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create index if not exists sga_sms_logs_created_at_idx
  on public.sga_sms_logs (created_at desc);
create index if not exists sga_sms_logs_recipient_idx
  on public.sga_sms_logs (recipient);

alter table public.sga_sms_logs enable row level security;

drop policy if exists "Admins can read SGA SMS logs" on public.sga_sms_logs;
create policy "Admins can read SGA SMS logs"
  on public.sga_sms_logs
  for select
  to authenticated
  using (
    exists (
      select 1 from public.user_roles ur
      where ur.user_id = auth.uid() and ur.role = 'admin'
    )
  );

comment on table public.sga_sms_logs is
  'Minimal audit log for transactional SMS sent through the Qolek gateway. Message bodies are not stored.';
