# Admin শিক্ষার্থী তালিকা — ফিল্টার ও CSV Export

**হালনাগাদ:** ২৩ নভেম্বর ২০২৬

## কী যুক্ত হয়েছে
- নাম, Student ID, শিক্ষার্থী/অভিভাবকের মোবাইল, অভিভাবকের নাম, শাখা বা শ্রেণির নাম দিয়ে সার্চ।
- শ্রেণি এবং শিক্ষার্থীর অবস্থা (সক্রিয়, নিষ্ক্রিয়, উত্তীর্ণ, স্থানান্তরিত) অনুযায়ী আলাদা ফিল্টার।
- তালিকায় মোট রেকর্ডের সঙ্গে ফিল্টার করে দেখা রেকর্ডের সংখ্যা।
- **CSV Export** বর্তমান সার্চ ও ফিল্টারের ফলাফলই export করে; অন্য শিক্ষার্থী এতে যোগ হয় না।
- CSV-তে বাংলা header, UTF-8 BOM এবং quote escaping আছে; spreadsheet formula injection-এর সাধারণ শুরু (=, +, -, @) নিরাপদ করার জন্য cell-এ apostrophe যোগ করা হয়।

## ব্যবহার
1. অনুমোদিত Admin account দিয়ে `/admin.html` লগইন করুন।
2. **শিক্ষার্থী** বিভাগ খুলুন।
3. প্রয়োজনে search, class ও status filter ব্যবহার করুন।
4. **CSV Export** চাপুন। ডাউনলোড ফাইলের নাম `sga-students-YYYY-MM-DD.csv`।

## Privacy
Export-এ শিক্ষার্থী ও অভিভাবকের যোগাযোগের তথ্য থাকতে পারে। শুধুমাত্র অনুমোদিত প্রশাসনিক কাজে ব্যবহার করুন; ব্যক্তিগত ডিভাইস/অনিরাপদ cloud-এ সংরক্ষণ বা অননুমোদিত ব্যক্তির সঙ্গে শেয়ার করবেন না। Export browser-এর authenticated Admin page থেকে হয়; কোনো নতুন backend endpoint বা SQL migration লাগে না।

## যাচাই
- Inline Admin script syntax compile check করা হয়েছে।
- Filter control, filter function, CSV button, UTF-8 BOM ও formula guard-এর static checks pass করেছে।
- Supabase live data, browser download, role/RLS এবং mobile layout বাস্তব account দিয়ে যাচাই করা হয়নি; deployment পর manual QA প্রয়োজন।


## স্বয়ংক্রিয় শিক্ষার্থী ID (৩০ নভেম্বর ২০২৬)
- নতুন শিক্ষার্থী যোগ করার সময় Admin-কে আর Student ID লিখতে হবে না। ফর্মের ID ঘরটি read-only এবং database থেকে তৈরি হবে।
- নতুন ID-এর ধরন: `SGA-YYYY-NNNNNN` (উদাহরণ: `SGA-2026-000001`)। উদাহরণটি শুধু format বোঝানোর জন্য; এটি কোনো বাস্তব শিক্ষার্থীর ID নয়।
- PostgreSQL sequence concurrent insert সামলায়; আগে থাকা Student ID পরিবর্তন হয় না।
- নতুন ID তৈরির জন্য `202611300001_student_code_generation.sql` migration আগে Supabase-এ চালাতে হবে। Migration ছাড়া নতুন ফর্মে student insert সফল হবে না, কারণ database-এর `student_code` কলাম বাধ্যতামূলক।
- সফল insert-এর পর database থেকে তৈরি ID-সহ student row ফেরত নিয়ে ID card/QR preview দেখানো হয়।

## যাচাইয়ের সীমা
Admin HTML-এর পরিবর্তন ও migration SQL staticভাবে পরীক্ষা করা হয়েছে। Supabase project-এ migration apply, concurrent insert, RLS এবং বাস্তব ID card/QR preview এই run-এ live যাচাই করা হয়নি। প্রথমে development/test project-এ পরীক্ষা করুন।


## ভর্তি আবেদন পর্যালোচনা ও অনুমোদন (৭ ডিসেম্বর ২০২৬)

- Admin আবেদন তালিকায় আবেদনকারীর তথ্য, অবস্থা এবং ব্যক্তিগত Admin note দেখতে ও সম্পাদনা করতে পারবেন।
- Pending/Under review আবেদন থেকে Rejected নির্বাচন করলে অবস্থা ও review metadata সংরক্ষিত হয়।
- **অনুমোদন ও শিক্ষার্থী তৈরি** বোতাম `sga_approve_admission(uuid)` RPC চালায়। একই database transaction-এ আবেদনটি lock হয়, যাচাই হয়, নতুন active student record তৈরি হয় এবং আবেদন approved হয়।
- Student ID database-এর বিদ্যমান auto-generation trigger থেকে আসে। একই আবেদন দ্বিতীয়বার অনুমোদন করলে RPC duplicate student তৈরি না করে error দেয়।
- Guardian-এর Auth account বা guardian link এই ধাপে স্বয়ংক্রিয়ভাবে তৈরি হয় না; সেটি আলাদা যাচাইকৃত workflow।

## প্রয়োজনীয় Supabase migration

`202612070001_admission_approval_student_creation.sql` চালানোর আগে অবশ্যই `202611300001_student_code_generation.sql` চালানো থাকতে হবে। Migration-টি Admin role যাচাই করে; `anon`-কে RPC execute করতে দেওয়া হয় না।

## যাচাইয়ের সীমা

এই পরিবর্তনে HTML/JS handler ও SQL-এর static consistency পরীক্ষা করা হয়েছে। Supabase-এ migration প্রয়োগ, Admin RLS, transaction rollback, বাস্তব আবেদন approve এবং student row তৈরি এই run-এ live পরীক্ষা করা হয়নি। Development project-এ migration চালিয়ে একটি test application দিয়ে end-to-end পরীক্ষা করুন.
