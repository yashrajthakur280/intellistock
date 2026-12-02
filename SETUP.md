# IntelliStock deployment and backend setup

## Important status
This package is a Vercel-ready web application. **Secure account creation, password login, shared cloud data and cross-account admin reporting require Supabase setup.** Without it, the app opens in demo mode for preview; demo accounts are browser-local and are not secure accounts. Do not treat demo mode as production authentication.

## Deploy frontend to Vercel
1. Create a Supabase project at https://supabase.com (free tier is suitable for an MVP).
2. In Supabase, open SQL Editor and run the complete `supabase-schema.sql` file.
3. In Supabase > Authentication > URL Configuration, add your Vercel deployment URL to Site URL and Redirect URLs.
4. Edit `index.html` near the bottom and set `SUPABASE_URL` and `SUPABASE_ANON_KEY` to the Project URL and anon/public key from Supabase Project Settings > API. The anon key is designed for browser use; **never use the service_role key in frontend code**.
5. Push `index.html`, `logo.svg`, `vercel.json`, `supabase-schema.sql` and this file to a GitHub repository.
6. Import that repository at https://vercel.com/new. Framework preset: Other; Build command: blank; Output directory: `.`. Deploy.
7. In Supabase Auth settings, enable email confirmation. Create your admin account using `yashrajsingh280@gmail.com`, then confirm the email. The SQL trigger assigns admin role only to that exact email. All other new accounts receive user role.
8. Sign out and sign back in. The Admin panel should appear.

## Admin security
The admin role is assigned server-side by the database trigger, not by a browser-side email comparison. Row-level security policies protect each user's business records. The admin-only RPC returns account directory information only to an authenticated admin. Do not manually expose service keys.

## Current product capabilities
- Sign up and sign in with Supabase Auth (once configured)
- Business profile creation
- Product add/edit/delete, search and stock status
- Sales and purchase transactions with stock updates
- Reorder point and simple moving-average baseline estimates
- Supplier directory, ABC classification and CSV export
- Admin overview: account list, platform product/transaction counts and platform sales totals
- About, Contact and Founder pages
- Responsive interface and IntelliStock logo

## Known MVP limitations before commercial launch
This is a functional MVP, not a fully audited enterprise inventory system. Transaction stock updates are currently two client-side database operations, so a production rollout should replace them with a single PostgreSQL RPC transaction to avoid partial updates under concurrent use. Forecasts are baseline estimates, not trained AI. Contact form opens the visitor's email application; it does not store submissions. Add privacy policy, terms, backups, monitoring, rate limits, email delivery, and security review before accepting paying customers. Founder/company information is limited to facts supplied for this build.
