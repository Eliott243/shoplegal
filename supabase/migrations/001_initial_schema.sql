-- Shopify Freelancer OS — initial schema + RLS
-- Run via: supabase db push (or SQL editor in Supabase dashboard)

-- Extensions
create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Profiles (extends auth.users)
-- ---------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text,
  avatar_url text,
  onboarding_completed boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- User settings (1:1 with profile)
-- ---------------------------------------------------------------------------
create table public.settings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade unique,
  theme_mode text not null default 'system' check (theme_mode in ('light', 'dark', 'system')),
  email_notifications boolean not null default true,
  audit_alerts boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Subscriptions (Stripe mirror)
-- ---------------------------------------------------------------------------
create type public.subscription_status as enum (
  'trialing',
  'active',
  'past_due',
  'canceled',
  'incomplete',
  'unpaid'
);

create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade unique,
  stripe_customer_id text,
  stripe_subscription_id text,
  status public.subscription_status not null default 'incomplete',
  price_id text,
  current_period_start timestamptz,
  current_period_end timestamptz,
  trial_ends_at timestamptz,
  cancel_at_period_end boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Clients
-- ---------------------------------------------------------------------------
create table public.clients (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  name text not null check (char_length(trim(name)) >= 1 and char_length(name) <= 200),
  email text check (email is null or email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
  company text check (company is null or char_length(company) <= 200),
  shopify_store_url text check (
    shopify_store_url is null
    or shopify_store_url ~* '^https?://[a-zA-Z0-9][a-zA-Z0-9\-]*\.myshopify\.com/?$'
    or shopify_store_url ~* '^[a-zA-Z0-9][a-zA-Z0-9\-]*\.myshopify\.com/?$'
  ),
  internal_notes text check (internal_notes is null or char_length(internal_notes) <= 10000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index clients_user_id_idx on public.clients (user_id);

-- ---------------------------------------------------------------------------
-- Stores (linked to client)
-- ---------------------------------------------------------------------------
create table public.stores (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  client_id uuid references public.clients (id) on delete set null,
  name text not null check (char_length(trim(name)) >= 1),
  store_url text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index stores_user_id_idx on public.stores (user_id);

-- ---------------------------------------------------------------------------
-- Shopify OAuth connections (tokens NEVER stored in client — server only)
-- ---------------------------------------------------------------------------
create table public.shopify_connections (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  store_id uuid references public.stores (id) on delete cascade,
  shop_domain text not null,
  scopes text,
  connected_at timestamptz not null default now(),
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index shopify_connections_user_id_idx on public.shopify_connections (user_id);

-- ---------------------------------------------------------------------------
-- Audits
-- ---------------------------------------------------------------------------
create type public.audit_status as enum ('pending', 'running', 'completed', 'failed');

create table public.audits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  client_id uuid references public.clients (id) on delete set null,
  store_url text not null,
  status public.audit_status not null default 'pending',
  overall_score int check (overall_score is null or (overall_score >= 0 and overall_score <= 100)),
  seo_score int check (seo_score is null or (seo_score >= 0 and seo_score <= 100)),
  speed_score int check (speed_score is null or (speed_score >= 0 and speed_score <= 100)),
  ux_score int check (ux_score is null or (ux_score >= 0 and ux_score <= 100)),
  conversion_score int check (conversion_score is null or (conversion_score >= 0 and conversion_score <= 100)),
  mobile_score int check (mobile_score is null or (mobile_score >= 0 and mobile_score <= 100)),
  error_message text,
  started_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index audits_user_id_idx on public.audits (user_id);
create index audits_created_at_idx on public.audits (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Audit reports (detailed recommendations JSON)
-- ---------------------------------------------------------------------------
create table public.audit_reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  audit_id uuid not null references public.audits (id) on delete cascade unique,
  summary text,
  recommendations jsonb not null default '[]'::jsonb,
  raw_analysis jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index audit_reports_user_id_idx on public.audit_reports (user_id);

-- ---------------------------------------------------------------------------
-- AI conversations & messages
-- ---------------------------------------------------------------------------
create table public.ai_conversations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  client_id uuid references public.clients (id) on delete set null,
  title text not null default 'New conversation',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index ai_conversations_user_id_idx on public.ai_conversations (user_id);

create table public.ai_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  conversation_id uuid not null references public.ai_conversations (id) on delete cascade,
  role text not null check (role in ('user', 'assistant', 'system')),
  content text not null check (char_length(trim(content)) >= 1 and char_length(content) <= 50000),
  tokens_used int,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index ai_messages_conversation_id_idx on public.ai_messages (conversation_id, created_at);

-- ---------------------------------------------------------------------------
-- Usage tracking (rate limits / plan quotas)
-- ---------------------------------------------------------------------------
create table public.usage_tracking (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  period_start date not null,
  audits_count int not null default 0,
  ai_messages_count int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, period_start)
);

-- ---------------------------------------------------------------------------
-- Activity logs (security audit trail)
-- ---------------------------------------------------------------------------
create type public.activity_action as enum (
  'auth.sign_in',
  'auth.sign_out',
  'auth.sign_up',
  'client.created',
  'client.updated',
  'client.deleted',
  'audit.started',
  'audit.completed',
  'audit.failed',
  'ai.message_sent',
  'subscription.checkout_started',
  'subscription.updated',
  'subscription.canceled',
  'settings.updated'
);

create table public.activity_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  action public.activity_action not null,
  resource_type text,
  resource_id uuid,
  metadata jsonb default '{}'::jsonb,
  ip_address inet,
  user_agent text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index activity_logs_user_id_idx on public.activity_logs (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- updated_at trigger
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();
create trigger settings_updated_at before update on public.settings
  for each row execute function public.set_updated_at();
create trigger subscriptions_updated_at before update on public.subscriptions
  for each row execute function public.set_updated_at();
create trigger clients_updated_at before update on public.clients
  for each row execute function public.set_updated_at();
create trigger stores_updated_at before update on public.stores
  for each row execute function public.set_updated_at();
create trigger shopify_connections_updated_at before update on public.shopify_connections
  for each row execute function public.set_updated_at();
create trigger audits_updated_at before update on public.audits
  for each row execute function public.set_updated_at();
create trigger audit_reports_updated_at before update on public.audit_reports
  for each row execute function public.set_updated_at();
create trigger ai_conversations_updated_at before update on public.ai_conversations
  for each row execute function public.set_updated_at();
create trigger ai_messages_updated_at before update on public.ai_messages
  for each row execute function public.set_updated_at();
create trigger usage_tracking_updated_at before update on public.usage_tracking
  for each row execute function public.set_updated_at();
create trigger activity_logs_updated_at before update on public.activity_logs
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- New user bootstrap
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1))
  );

  insert into public.settings (user_id) values (new.id);

  insert into public.subscriptions (user_id, status, trial_ends_at)
  values (new.id, 'trialing', now() + interval '14 days');

  insert into public.usage_tracking (user_id, period_start)
  values (new.id, date_trunc('month', now())::date);

  insert into public.activity_logs (user_id, action, metadata)
  values (new.id, 'auth.sign_up', jsonb_build_object('email', new.email));

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.settings enable row level security;
alter table public.subscriptions enable row level security;
alter table public.clients enable row level security;
alter table public.stores enable row level security;
alter table public.shopify_connections enable row level security;
alter table public.audits enable row level security;
alter table public.audit_reports enable row level security;
alter table public.ai_conversations enable row level security;
alter table public.ai_messages enable row level security;
alter table public.usage_tracking enable row level security;
alter table public.activity_logs enable row level security;

-- Profiles
create policy "profiles_select_own" on public.profiles for select using (auth.uid() = id);
create policy "profiles_update_own" on public.profiles for update using (auth.uid() = id);

-- Settings
create policy "settings_all_own" on public.settings for all using (auth.uid() = user_id);

-- Subscriptions (read-only for users; writes via service role / webhooks)
create policy "subscriptions_select_own" on public.subscriptions for select using (auth.uid() = user_id);

-- Clients
create policy "clients_all_own" on public.clients for all using (auth.uid() = user_id);

-- Stores
create policy "stores_all_own" on public.stores for all using (auth.uid() = user_id);

-- Shopify connections
create policy "shopify_connections_all_own" on public.shopify_connections for all using (auth.uid() = user_id);

-- Audits
create policy "audits_all_own" on public.audits for all using (auth.uid() = user_id);

-- Audit reports
create policy "audit_reports_all_own" on public.audit_reports for all using (auth.uid() = user_id);

-- AI
create policy "ai_conversations_all_own" on public.ai_conversations for all using (auth.uid() = user_id);
create policy "ai_messages_all_own" on public.ai_messages for all using (auth.uid() = user_id);

-- Usage
create policy "usage_select_own" on public.usage_tracking for select using (auth.uid() = user_id);

-- Activity logs (insert via client, select own)
create policy "activity_logs_select_own" on public.activity_logs for select using (auth.uid() = user_id);
create policy "activity_logs_insert_own" on public.activity_logs for insert with check (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- Helper: active subscription check
-- ---------------------------------------------------------------------------
create or replace function public.has_active_subscription(p_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.subscriptions s
    where s.user_id = p_user_id
      and (
        s.status = 'active'
        or (s.status = 'trialing' and (s.trial_ends_at is null or s.trial_ends_at > now()))
      )
  );
$$;

grant execute on function public.has_active_subscription to authenticated;
