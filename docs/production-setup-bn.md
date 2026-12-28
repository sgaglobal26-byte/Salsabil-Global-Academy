# সালসাবিল গ্লোবাল একাডেমি — Supabase ও Admin নিরাপত্তা সেটআপ

## বর্তমান প্রজেক্ট পর্যালোচনা
- GitHub repository: `sgaglobal26-byte/Salsabil-Global-Academy`
- Vercel project: `salsabil-global-academy`
- বর্তমান architecture: static HTML pages; repository-তে `package.json`/Next.js app নেই।
- Public site, Admin, Teacher ও Student/Guardian routes Vercel-এ HTTP 200 দিচ্ছে।
- Browser client-এ Supabase project reference এবং publishable key আছে। Publishable/anon key গোপন credential নয়; তবে সব table-এ RLS বাধ্যতামূলক। Service-role key কখনো browser code-এ রাখা যাবে না।
- Admin/Teacher/Parent sign-in বর্তমানে Supabase JS browser client দিয়ে হয়; এটি এখনো Next.js SSR/HttpOnly-cookie session নয়। Database RLS হলো আসল data boundary।
- Admin account তৈরি করার privileged কাজ Supabase Edge Function `admin-create-user`-এ করা হয়েছে; function JWT ও admin role যাচাই করে server-side service-role client ব্যবহার করে।
- Vercel project-এ বর্তমানে কোনো Environment Variable configured নেই। বর্তমান static client-এর public Supabase config HTML-এ আছে; ভবিষ্যৎ Vercel server-side API/SSR-এর জন্য server-only variables লাগবে।
- Supabase project ref source-এ `qzblmxcbgmdwkdmfsvuj` দেখা যাচ্ছে; Supabase Dashboard/CLI access ছাড়া database বা deployed function-এর অবস্থা নিশ্চিত করা যায়নি। Edge Function CORS কেবল academy-র পরিচিত Vercel production aliases গ্রহণ করে।

## Migration চালানোর ক্রম
Supabase SQL Editor-এ নিচের migration-গুলো ক্রমানুসারে চালান:
1. `supabase/migrations/202611120001_initial_school_management.sql`
2. `supabase/migrations/202611120002_student_guardian_contact.sql`
3. `supabase/migrations/202611130001_teacher_section_rls.sql`
4. `supabase/migrations/202611160001_home_page_content.sql`
5. `supabase/migrations/202611160002_admin_dashboard_summary.sql`
6. `supabase/migrations/202611160003_finance_expenses.sql`
7. `supabase/migrations/202611160004_leadership_profiles.sql`
8. `supabase/migrations/202611190001_student_qr_tokens.sql`
9. `supabase/migrations/202611190002_student_id_card_details.sql`
10. `supabase/migrations/202611190003_student_photos_id_cards.sql`
11. `supabase/migrations/202611190004_teacher_attendance_reports.sql`
12. `supabase/migrations/202611220001_monthly_recurring_invoices.sql`
13. `supabase/migrations/202611220002_shareholder_income.sql`
14. `supabase/migrations/202611300001_student_code_generation.sql`

তৃতীয় migration শিক্ষককে নির্দিষ্ট section-এ সীমাবদ্ধ করে। চতুর্থ migration Home Page-এর সম্পাদনাযোগ্য content table তৈরি করে। পঞ্চম migration admin-only dashboard summary function তৈরি করে। পরের migration-গুলো leadership, finance, QR/ID card, student photo, teacher attendance, recurring invoice ও shareholder income সুবিধা যোগ করে। চতুর্দশ migration নতুন শিক্ষার্থীর ID ডেটাবেজের sequence ও trigger দিয়ে তৈরি করে; আগে থাকা ID অপরিবর্তিত থাকে। Migration প্রয়োগের আগে development project-এ পরীক্ষা করুন।

## Edge Function deploy
Repository-তে function source: `supabase/functions/admin-create-user/index.ts`।
Supabase CLI ব্যবহার করে project link করার পর:
```bash
supabase link --project-ref qzblmxcbgmdwkdmfsvuj
supabase functions deploy admin-create-user
```
Supabase Edge Function environment-এ `SUPABASE_URL`, `SUPABASE_ANON_KEY` ও `SUPABASE_SERVICE_ROLE_KEY` উপস্থিত আছে কি না Dashboard থেকে নিশ্চিত করুন। Service-role key প্রয়োজন হলে Supabase secret হিসেবে সেট করুন; ChatGPT, GitHub, HTML বা Vercel public variable-এ paste করবেন না। `supabase/config.toml`-এ JWT verification চালু আছে।

## প্রথম Admin তৈরি
1. প্রতিষ্ঠানের অনুমোদিত Admin-এর Auth user Supabase Dashboard থেকে তৈরি করুন।
2. Auth user-এর UUID নিয়ে SQL Editor-এ চালান:
```sql
insert into public.user_roles (user_id, role)
values ('<ADMIN_AUTH_USER_UUID>', 'admin');
```
3. Admin login দিয়ে `user_roles` read এবং dashboard data access যাচাই করুন।
4. Teacher/Parent account কেবল Admin panel থেকে তৈরি করুন। Teacher-কে class/section এবং Parent-কে নির্দিষ্ট student-এর সঙ্গে যুক্ত করুন।

## নিরাপত্তা যাচাই — বাস্তব শিক্ষার্থীর তথ্য ছাড়া
- আলাদা synthetic Admin, Teacher ও Parent test account ব্যবহার করুন।
- Parent A যেন Parent B-এর student, attendance, result বা fee দেখতে না পারে।
- Section A-এর teacher যেন Section B-এর row পড়তে বা attendance লিখতে না পারে।
- Teacher যেন unassigned class-এর row পড়তে বা লিখতে না পারে।
- Anonymous user যেন student, role, fee, attendance বা admission application table পড়তে না পারে।
- Admin ছাড়া কেউ role assignment, admission review, fee বা student record পরিবর্তন করতে না পারে।
- Browser bundle/source-এ service-role key নেই নিশ্চিত করুন।
- Private Storage bucket, file type/size validation, backups, MFA ও audit log production launch-এর আগে configure করুন।

## এখনো বাকি / access blocker
- Supabase Dashboard/CLI project access এই development session-এ নেই; migration বাস্তব database-এ apply বা deployed function verify করা যায়নি।
- Supabase Edge Function deploy এবং service-role secret availability নিশ্চিত করতে হবে।
- First Admin Auth user ও `admin` role প্রতিষ্ঠানের অনুমোদিত ব্যক্তি নিজে তৈরি করবেন।
- পূর্ণ server-side session (Next.js SSR/HttpOnly cookie) এখনো নেই। বর্তমান static pages Supabase browser Auth + strict RLS ব্যবহার করে। এটিকে production SSR architecture-এ রূপান্তর আলাদা migration phase।
- Vercel environment variables এখনো শূন্য; SSR/API migration-এর আগে server-only Supabase URL/key configuration করতে হবে।

**বাস্তব student/guardian/teacher personal data দেবেন না যতক্ষণ migration, Edge Function, RLS isolation tests, private file storage এবং backup যাচাই সম্পন্ন না হয়।**


## Admin dashboard summary যাচাই
পঞ্চম migration চালানোর পর অনুমোদিত Admin account দিয়ে `/admin.html` খুলুন। মোট শিক্ষার্থী/শিক্ষক/শ্রেণি, অপেক্ষমাণ ভর্তি, আজকের উপস্থিতি, চলতি মাসের ফি আদায়, বকেয়া এবং আসন্ন পরীক্ষার সংখ্যা ডেটাবেজ থেকে আসার কথা। Dashboard-এ migration-সংক্রান্ত বার্তা দেখালে SQL Editor-এ পঞ্চম migration সফল হয়েছে কি না এবং `user_roles`-এ ঐ Auth user-এর `admin` role আছে কি না যাচাই করুন। Parent/Teacher account দিয়ে RPC call করলে `42501` permission error হওয়া প্রত্যাশিত। এই development run-এ Supabase Dashboard access না থাকায় migration বাস্তব project-এ প্রয়োগ বা runtime result যাচাই করা হয়নি.


## স্বয়ংক্রিয় শিক্ষার্থী ID যাচাই
চতুর্দশ migration সফলভাবে চালানোর পর Admin account দিয়ে `/admin.html` → **শিক্ষার্থী** বিভাগে একটি পরীক্ষামূলক রেকর্ড যোগ করুন। Student ID ঘরটি স্বয়ংক্রিয়; সংরক্ষণের পর তালিকায় `SGA-YYYY-NNNNNN` আকারের ID দেখা উচিত এবং নতুন ID card/QR preview খুলবে। একই সময়ে একাধিক Admin নতুন শিক্ষার্থী যোগ করলেও PostgreSQL sequence আলাদা ID দেয়। প্রথমে development/test project-এ যাচাই করুন; বাস্তব শিক্ষার্থীর তথ্য দিয়ে পরীক্ষা করবেন না। এই development run-এ Supabase database access না থাকায় migration বাস্তবে apply বা trigger execute করে দেখা হয়নি।


**Migration version note:** leadership migration-টি dashboard summary migration-এর সঙ্গে একই version prefix (`202611160002`) ব্যবহার করছিল। Supabase CLI-তে version সংঘর্ষ এড়াতে SQL অপরিবর্তিত রেখে ফাইলটি `202611160004_leadership_profiles.sql` নামে রাখা হয়েছে। SQL idempotent (`create table if not exists`, policy replace, bucket upsert); আগে চালানো থাকলেও পুনরায় চালানো নিরাপদ হওয়ার কথা।

## Qolek SMS log schema compatibility (২৮ ডিসেম্বর ২০২৬)

কিছু ক্ষেত্রে SQL Editor-এ আগে তৈরি করা সহজ SMS log table-এ Edge Function-এর প্রয়োজনীয় `message_length`, `error_code` ও `created_by` কলাম থাকে না। তাই Function deploy করার আগে `202612280001_qolek_sms_logs_compat.sql` migration চালান। এটি অনুপস্থিত কলাম ও index যোগ করে; আগে থেকেই থাকলে পুনরায় যোগ করে না। SMS body বা API secret এই table-এ সংরক্ষণ করা হয় না।

Qolek-এর API v2 documentation-এ base URL `https://api.qsms.com.bd/v2`, authentication header `X-API-KEY` ও `X-API-SECRET`, এবং `POST /sms/send` দেখানো হয়েছে। Provider-এর dashboard-এ API access ও অনুমোদিত Sender ID নিশ্চিত না করে বাস্তব SMS পাঠাবেন না। API credentials কেবল Supabase Edge Function Secrets-এ থাকবে।

Function deploy করার জন্য project folder-এ Supabase CLI login ও project link সম্পন্ন করে:
```bash
supabase functions deploy qolek-send-sms --use-api
```
তারপর Edge Function Secrets-এ `QSMS_API_KEY`, `QSMS_API_SECRET`, `QSMS_DEFAULT_SENDER_ID` এবং প্রয়োজনে `QSMS_BASE_URL` যোগ করতে হবে। এই repository update নিজে থেকে Supabase database migration বা Edge Function deploy করে না।
