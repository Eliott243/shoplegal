# Shopify Freelancer OS

SaaS for Shopify freelancers — clients, Shopify audits, AI assistant, and billing in one workspace.

Repository: [Eliott243/shoplegal](https://github.com/Eliott243/shoplegal)

## Stack

- **Flutter** 3.2+
- **Riverpod** — state management
- **GoRouter** — navigation & auth redirects
- **Supabase** — email/password auth + Postgres
- **flutter_dotenv** — local config
- **Google Fonts (Inter)** · **Flutter Animate** · **Responsive Framework**

## Getting started

```bash
cp .env.example .env   # add SUPABASE_URL and SUPABASE_ANON_KEY
flutter pub get
flutter run -d chrome   # or: flutter run -d web-server --web-port=8080
```

See **[MIGRATION.md](MIGRATION.md)** for Supabase SQL migrations, auth URL config, and Edge Functions.

### Auth (email + password only)

- Sign up / sign in / reset password via Supabase Auth
- No Google or OAuth in this app
- For local dev: Supabase Dashboard → Authentication → **Confirm email OFF** (optional)
- Site URL: `http://localhost:8080` (or your dev port)

## Project structure

```
lib/
├── main.dart, app.dart
├── core/          # config, router, theme, supabase bootstrap
├── features/
│   ├── auth/      # welcome, sign in, sign up, reset password
│   ├── onboarding/
│   ├── dashboard/, clients/, shopify_audit/, ai_assistant/
│   └── settings/  # billing, theme, sign out
└── shared/        # shell, widgets
supabase/migrations/   # 001–004 schema + RLS
```

## Plans

| Plan   | Price   |
|--------|---------|
| Trial  | 14 days |
| Solo   | $29/mo  |
| Agency | $79/mo  |

## License

Proprietary.
