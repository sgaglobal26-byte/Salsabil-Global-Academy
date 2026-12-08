## Parent Portal and Guardian Linking

New pages:
- /parent.html: Parent-role login with email or Supabase Phone Auth, child selector, attendance, published exam results, fee invoices/payments, and parent/all notices. RLS remains the authoritative access boundary.
- /guardian-admin.html: Admin-only page to link an existing parent Auth account to up to 20 active students through the database RPC.

Required migration: supabase/migrations/202612080001_parent_guardian_multi_student_links.sql. Apply it after the earlier school-management migrations. It adds sga_admin_link_guardian and validates the Admin role, parent role, active student IDs, and maximum link count. The existing student_guardians composite key supports many-to-many parent/student links.

Parent account provisioning is intentionally separate: create the Auth user through the existing verified server-side account workflow, assign the parent role in user_roles, and populate profiles. Then use guardian-admin.html to link children. No password is displayed or stored in these pages. Do not expose the Supabase service-role key in browser code.

Before production use, test RLS for student_guardians, attendance, exam_results, fee_invoices, fee_payments, and notices using real parent accounts. Notice audience filtering in the UI is supplementary; equivalent database policies must enforce it. This source update does not apply migrations to Supabase or verify live data.