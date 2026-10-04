# Scouts Solar Saarthi

A responsive Next.js App Router site for learning about renewable energy and sharing moderated Scouts Solar Saarthi activities. It uses Supabase Auth, Postgres, and private Storage, with Tailwind CSS and Vercel-ready build scripts.

## What is included

- Public Home, About, Learn, SSS Tasks, Community Q&A, Events, Resources, Feedback, Contact, Privacy, and Terms pages
- Email/password, existing-user email link, and Google sign-in; adult profile and date-of-birth gate
- Adult dashboard for tasks, questions, answers, feedback, contact messages, and deletion requests
- Admin queue, oldest first, with 48-hour flags, photo inspection, approval or rejection with reason, verified answers, user management, content management, and an activity log
- Private task photo bucket; JPG/PNG intake up to 5 MB each and five per task, compressed to JPG in the browser before upload
- SQL migration with RLS on all application tables and Storage policies
- Marked placeholder seed data: three tasks, three Q&A threads, five Learn articles, and two events

The site displays sample content when Supabase is not configured. Sign-in and submission buttons are disabled in that mode. The connected site reads published data from Supabase and requires the seed file to show samples.

## Requirements

- Node.js 20.9 or newer and npm
- A **dedicated** Supabase project for this site
- Docker if you want the full local Supabase stack
- A Vercel project for deployment

## Local setup

```bash
npm ci
cp .env.example .env.local
```

Create a new Supabase project. In its **Connect** panel, copy the project URL and **publishable** key into `.env.local`:

```dotenv
NEXT_PUBLIC_SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Never put a service-role or secret key in a `NEXT_PUBLIC_` variable.

Apply both SQL files in [`supabase/migrations`](supabase/migrations) to the dedicated project in timestamp order. With the Supabase CLI, authenticate and link the project, then run:

```bash
npx supabase login
npx supabase link --project-ref YOUR_PROJECT_REF
npx supabase db push
```

To load the clearly marked examples in a remote project, run [`supabase/seed.sql`](supabase/seed.sql) once in the Supabase SQL Editor. The CLI's `db push` applies migrations but does not apply `seed.sql` to a remote project. For an entirely local Supabase stack, use `npx supabase start` and `npx supabase db reset`; [`supabase/config.toml`](supabase/config.toml) already points to the seed file. The seed script is safe to rerun because it uses stable IDs and `ON CONFLICT` checks. For local Supabase, copy the local API URL and key shown by `npx supabase status` into `.env.local`; the included auth templates set cookie-based sessions for confirmation and magic links.

In Supabase **Authentication → URL Configuration**, set the site URL and allow redirect URLs for both `/auth/confirm` (email) and `/auth/callback` (Google) on `http://localhost:3000` and your deployed domain. Enable email/password. To use Google, configure the Google provider in Supabase Auth and its OAuth consent screen, including the Supabase callback URL shown in the provider setup. For server-side email sessions, edit the **Confirm signup** and **Magic link** email templates so their buttons point to `{{ .RedirectTo }}?token_hash={{ .TokenHash }}&type=email`. The `/auth/confirm` route verifies the token hash and sets the session cookie. Email link sign-in is for existing accounts; users create an account with a password or Google first. See the [Supabase email template guide](https://supabase.com/docs/guides/auth/auth-email-templates) for the template variables.

Start the site:

```bash
npm run dev
```

Open `http://localhost:3000`. To check the production build, run `npm run build` and `npm run start`.

## Create the first admin

Sign up with an adult account and confirm its email. In the Supabase SQL Editor, run the following with **your account email**. The SQL Editor uses the project administrator role; ordinary users cannot grant themselves admin access.

```sql
update public.profiles
set role = 'admin'
where id = (select id from auth.users where email = 'you@example.com')
  and date_of_birth is not null
  and adult_confirmed = true;
```

Make sure exactly one row changed. Sign out and back in, then open `/admin`. You can promote or suspend other users from the admin panel. The panel prevents admins from changing their own access.

## How moderation works

Every new task, question, answer, feedback message, contact message, and deletion request starts `pending`. The queue is sorted oldest first; items over 48 hours are highlighted. **All submissions** also lets admins revisit approved and rejected items. An admin checks the text and, for tasks, every photo for consent, safety, and information identifying minors. The admin may edit text and approve, or reject with a plain-text reason. Answers can be marked verified. Feedback stays private unless the admin explicitly selects **Publish this feedback publicly**. Contact and deletion requests stay private.

The author sees the current status and rejection reason in **My dashboard**. Editing an approved submission changes its status back to `pending` and removes it from public view until approval. Database triggers and RLS enforce these rules even if someone bypasses the site interface. Admin actions are recorded in `activity_log`.

For a deletion request, the admin panel removes that user's task photos and resource files, then calls a guarded database function that deletes the Auth account and its associated profile and submissions. Process requests promptly and review any external backups or retention obligations separately.

Admins can publish Learn lessons, Events, and Resources in **Content**. A published Learn lesson needs a diagram from the built-in illustration set and a short quiz; the lesson body must be under 400 words. Events need a date and time. Resources can include an admin-uploaded PDF, DOCX, or TXT file up to 10 MB. Files stay private until the resource is published; download links are short-lived.

## Content and safety rules

The app and database reject links in task descriptions, feedback, questions, and answers, and limit those fields to 2,000 characters. Tasks and questions require at least one SDG tag (4, 7, or 13). Photos are allowed only for tasks, with up to five JPG/PNG files of at most 5 MB each. The browser recompresses and strips metadata before uploading. Storage is private; public pages receive short-lived signed URLs only for approved task photos. Adults must confirm consent from everyone pictured, including parents or guardians of minors. Admins still have to inspect every photo before publication.

The sample illustrations and copy are placeholders. Replace them and review the Privacy and Terms pages, legal contact details, retention policy, official logo, programme dates, and resources before launch.

## Deployment on Vercel

Import this repository as a Vercel Next.js project. Set the two environment variables above in the Vercel project, build with `npm run build`, and add the production callback URL to Supabase Auth redirect URLs. Deploy only after the migration and first-admin setup have completed. No service-role key is needed by this app.

## Verification

```bash
npm run typecheck
npm run lint
npm test
npm run build
```

[`tests/rls.sql`](tests/rls.sql) checks visitor, author, and admin visibility plus approval and approved-edit behavior. It requires an isolated PostgreSQL database with minimal Auth and Storage test schemas or a disposable Supabase local database. Do not run the test against production because it creates test users before rolling them back. A local migration and seed run was tested with PostgreSQL 16; the app targets the Postgres version supplied by Supabase.
