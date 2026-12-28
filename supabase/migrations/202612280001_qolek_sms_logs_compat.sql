-- Compatibility patch for the Qolek SMS log table.
-- Supports both the original repository migration and the simplified
-- table definition that may have been run manually in Supabase SQL Editor.
-- Safe to run more than once.

alter table public.sga_sms_logs
  add column if not exists message_length integer not null default 0,
  add column if not exists error_code text,
  add column if not exists created_by uuid references auth.users(id) on delete set null;

create index if not exists sga_sms_logs_created_at_idx
  on public.sga_sms_logs (created_at desc);

create index if not exists sga_sms_logs_recipient_idx
  on public.sga_sms_logs (recipient);

comment on column public.sga_sms_logs.message_length is
  'Character count only; SMS body is never stored.';
comment on column public.sga_sms_logs.error_code is
  'Provider or HTTP error code; do not store credentials or message bodies.';
