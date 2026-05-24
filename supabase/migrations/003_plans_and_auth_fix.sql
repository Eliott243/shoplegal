-- Plan tiers: trial | solo ($29) | agency ($79)
alter table public.profiles
  add column if not exists plan text not null default 'trial'
  check (plan in ('trial', 'solo', 'agency'));

alter table public.subscriptions
  add column if not exists plan_tier text default 'trial'
  check (plan_tier is null or plan_tier in ('trial', 'solo', 'agency'));

-- Safer new-user bootstrap (idempotent + explicit enum cast)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name, plan)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data->>'full_name', split_part(coalesce(new.email, 'user'), '@', 1)),
    'trial'
  )
  on conflict (id) do update set
    email = excluded.email,
    full_name = excluded.full_name;

  insert into public.settings (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  insert into public.subscriptions (user_id, status, trial_ends_at, plan_tier)
  values (new.id, 'trialing', now() + interval '14 days', 'trial')
  on conflict (user_id) do nothing;

  insert into public.usage_tracking (user_id, period_start)
  values (new.id, date_trunc('month', now())::date)
  on conflict (user_id, period_start) do nothing;

  insert into public.activity_logs (user_id, action, metadata)
  values (
    new.id,
    'auth.sign_up'::public.activity_action,
    jsonb_build_object('email', new.email)
  );

  return new;
exception
  when others then
    raise warning 'handle_new_user failed for %: %', new.id, sqlerrm;
    return new;
end;
$$;

-- Sync profile.plan when subscription changes (via service role / webhook)
create or replace function public.sync_profile_plan_from_subscription()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.plan_tier is not null and new.status in ('active', 'trialing') then
    update public.profiles set plan = new.plan_tier where id = new.user_id;
  end if;
  return new;
end;
$$;

drop trigger if exists on_subscription_plan_sync on public.subscriptions;
create trigger on_subscription_plan_sync
  after insert or update of plan_tier, status on public.subscriptions
  for each row execute function public.sync_profile_plan_from_subscription();
