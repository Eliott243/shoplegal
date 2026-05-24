# Migration: Prototype → Production SaaS

## Phase 1 — Done in this branch

- [x] Supabase schema + RLS (`supabase/migrations/`)
- [x] Edge Functions: audit, AI, Stripe checkout/portal/webhook
- [x] Real Supabase Auth (sign up, sign in, sign out, reset password)
- [x] Menu reduced to: Dashboard, Clients, Shopify Audit, AI Assistant, Settings
- [x] Clients CRUD (persisted)
- [x] Dashboard (real counts + activity)
- [x] Shopify Audit (Edge Function + history)
- [x] AI Assistant (Edge Function + conversations)
- [x] Subscription gate + Pricing page
- [x] Removed mock data from active UI paths

## Phase 2 — Your setup (required)

### 1. Create Supabase project

1. https://supabase.com → New project
2. Copy **Project URL** and **anon public key** → `.env`
3. SQL Editor → run migrations in order:
   - `001_initial_schema.sql`
   - `002_usage_increment.sql`
   - `003_plans_and_auth_fix.sql`
   - `004_pagespeed_audit.sql` (FCP, LCP, TBT, Speed Index columns)

4. Redeploy Edge Function after Week 1 changes:
   ```bash
   supabase functions deploy run-shopify-audit
   ```

### 1b. Email/password only (no Google OAuth)

The app uses **email + password only**. Do not enable Google/GitHub unless you add OAuth back in code.

In Supabase Dashboard → **Authentication** → **URL Configuration**:

| Field | Value (local dev) |
|-------|-------------------|
| Site URL | `http://localhost:8080` |
| Redirect URLs | `http://localhost:8080/**` |

**Authentication** → **Providers** → Email:

- Enable **Sign up**
- For dev: disable **Confirm email** (or handle confirmation dialog in app)
- Minimum password length: 6+ (app requires 8)

If **Confirm email** is ON: after signup, user must click email link before sign-in (app shows a dialog).

### 2. Deploy Edge Functions

```bash
npm i -g supabase
supabase login
supabase link --project-ref YOUR_REF
supabase secrets set OPENAI_API_KEY=sk-...
supabase secrets set STRIPE_SECRET_KEY=sk_...
supabase secrets set STRIPE_WEBHOOK_SECRET=whsec_...
supabase secrets set STRIPE_PRICE_ID=price_...
supabase functions deploy run-shopify-audit
supabase functions deploy ai-chat
supabase functions deploy create-checkout-session
supabase functions deploy create-portal-session
supabase functions deploy stripe-webhook
```

### 3. Stripe webhook

Point to: `https://YOUR_REF.supabase.co/functions/v1/stripe-webhook`

Events: `checkout.session.completed`, `customer.subscription.updated`, `customer.subscription.deleted`

### 4. Auth providers (optional)

Supabase Dashboard → Authentication → Providers → Google / GitHub

### 5. Run app

```bash
flutter pub get
flutter run -d web-server --web-port=8080
```

## Phase 3 — Next engineering

- [ ] OAuth Shopify (Admin API) — `shopify_connections` table ready
- [ ] PDF export for `audit_reports`
- [ ] Rate limiting on Edge Functions (Upstash / Supabase)
- [ ] Google/GitHub buttons on Welcome screen
- [ ] Persist theme to `settings` table
- [ ] E2E tests with Supabase local

## Security checklist

| Control | Status |
|---------|--------|
| RLS on all tables | ✅ |
| Secrets in Edge Functions only | ✅ |
| Input validation client-side | ✅ |
| Activity audit log | ✅ |
| Subscription gate audit/AI | ✅ |
| No tokens in Flutter client | ✅ |

## Removed from navigation (code kept, not routed)

- Projects, Tasks, Notes, Invoices, Stores

Delete folders when no longer needed.
