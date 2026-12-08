# Admin video upload and website video gallery

## Supabase setup (required once)
Apply `supabase/migrations/202612080002_school_video_library.sql` in the Supabase SQL Editor. It creates the `school-videos` Storage bucket (public playback, Admin-only writes, maximum 100 MiB, MP4/WebM/OGG/QuickTime) and the `school_videos` metadata table with RLS. The policies use the existing `public.sga_is_admin()` role helper.

## Admin workflow
1. Sign in to `/admin.html` using an account with the Admin role.
2. Open **ভিডিও আপলোড** from the Admin sidebar.
3. Choose an MP4, WebM, OGG or MOV video up to 100 MiB, enter a Bengali title and optional description, then choose whether to publish immediately.
4. Unpublished videos remain visible only to Admins. Published videos appear in the public website's **ভিডিও গ্যালারি** section.
5. Admin can unpublish or delete a video. Deletion removes the Storage object and metadata record.

## Notes
- This is direct browser-to-Supabase Storage upload; the browser only uses the existing Supabase publishable key and authenticated Admin session. Never place a service-role key in HTML.
- Public bucket means published media URLs are publicly playable. Do not upload private student footage or identifiable children without appropriate guardian consent and institutional authorization.
- 100 MiB is the bucket-level file cap. Confirm the Supabase project's Storage quota and plan allow the chosen file.
- Migration application and real upload/playback must be verified in the live Supabase project; a successful Vercel deployment alone does not prove Storage is configured.
