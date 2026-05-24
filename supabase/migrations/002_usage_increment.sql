-- Increment audit usage (called from Edge Function with service role)
create or replace function public.increment_audit_usage(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_period date := date_trunc('month', now())::date;
begin
  insert into public.usage_tracking (user_id, period_start, audits_count)
  values (p_user_id, v_period, 1)
  on conflict (user_id, period_start)
  do update set audits_count = usage_tracking.audits_count + 1;
end;
$$;

create or replace function public.increment_ai_usage(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_period date := date_trunc('month', now())::date;
begin
  insert into public.usage_tracking (user_id, period_start, ai_messages_count)
  values (p_user_id, v_period, 1)
  on conflict (user_id, period_start)
  do update set ai_messages_count = usage_tracking.ai_messages_count + 1;
end;
$$;
