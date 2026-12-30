-- ============================================================
--  Nasmo — إعداد قاعدة بيانات Supabase من الصفر
--  نفّذ هذا الملف كاملاً مرة واحدة في SQL Editor داخل Supabase
--  (Database > SQL Editor > New query > الصق الكود > Run)
-- ============================================================

-- ── 1. حذف الجداول القديمة (إن وُجدت) ──────────────────────
drop table if exists push_subscriptions cascade;
drop table if exists visit_schedules  cascade;
drop table if exists students         cascade;
drop table if exists practice_shares  cascade;
drop table if exists plc_goals        cascade;
drop table if exists tasks            cascade;
drop table if exists indicator_status cascade;
drop table if exists notifications    cascade;
drop table if exists submissions      cascade;
drop table if exists app_settings     cascade;
drop table if exists site_settings    cascade;
drop table if exists profiles         cascade;
drop table if exists communities      cascade;

-- ── 2. حذف الدوال المساعدة القديمة (إن وُجدت) ──────────────
drop function if exists my_role();
drop function if exists my_school();

-- ── 3. إنشاء الجداول ─────────────────────────────────────────

-- المجتمعات المهنية
create table communities (
  id           uuid primary key default gen_random_uuid(),
  school       text not null,
  name         text not null,
  meeting_day  text,
  meeting_time text,
  created_at   timestamptz default now()
);

-- حسابات المستخدمين (id يطابق auth.users.id تلقائيًا)
create table profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  username     text unique not null,
  full_name    text not null,
  role         text not null check (role in ('coordinator','principal','teacher','admin')),
  school       text not null,
  community_id uuid references communities(id),
  specialty    text,
  phone        text,
  email        text,
  created_at   timestamptz default now()
);

-- الإشعارات
create table notifications (
  id          uuid primary key default gen_random_uuid(),
  school      text not null,
  sender_id   uuid references profiles(id),
  sender_name text,
  target_type text not null check (target_type in ('school','community','user')),
  target_id   uuid,
  type        text not null default 'general' check (type in ('meeting','submission','demo','general')),
  title       text not null,
  body        text,
  due_date    date,
  read_by     jsonb default '[]'::jsonb,
  created_at  timestamptz default now()
);

-- النماذج المُدخَلة
create table submissions (
  id                  uuid primary key default gen_random_uuid(),
  form_type           text not null,
  school              text not null,
  created_by          uuid references profiles(id),
  created_by_name     text,
  payload             jsonb not null,
  status              text not null default 'draft',
  preparer_signature  text,
  principal_signature text,
  principal_comment   text,
  principal_rating    int check (principal_rating between 0 and 100),
  principal_note      text,
  submitted_at        timestamptz,
  approved_at         timestamptz,
  created_at          timestamptz default now(),
  updated_at          timestamptz default now()
);

-- المهام
create table tasks (
  id                     uuid primary key default gen_random_uuid(),
  school                 text not null,
  community_id           uuid references communities(id),
  created_by             uuid references profiles(id),
  created_by_name        text,
  assigned_to            uuid references profiles(id),
  assigned_to_name       text,
  title                  text not null,
  description            text,
  due_date               date,
  status                 text not null default 'pending' check (status in ('pending','done')),
  teacher_notes          text,
  evidence_files         jsonb default '[]'::jsonb,
  completed_at           timestamptz,
  principal_status       text check (principal_status in ('approved','returned')),
  principal_rating       int check (principal_rating between 0 and 100),
  principal_note         text,
  principal_reviewed_at  timestamptz,
  coordinator_status     text check (coordinator_status in ('returned')),
  coordinator_note       text,
  coordinator_reviewed_at timestamptz,
  created_at             timestamptz default now()
);

-- إعدادات المدرسة
create table app_settings (
  school            text primary key,
  semester_start    date,
  current_semester  text default '2'
);

-- حالة مؤشرات البرنامج
create table indicator_status (
  id           uuid primary key default gen_random_uuid(),
  school       text not null,
  indicator_id text not null,
  done         boolean default false,
  done_by      text,
  done_at      timestamptz,
  unique (school, indicator_id)
);

-- إعدادات الموقع العامة
create table site_settings (
  id               text primary key default 'global',
  program_title    text,
  program_subtitle text,
  academic_year    text
);

-- خطط التحسين الفصلية
create table plc_goals (
  id                    uuid primary key default gen_random_uuid(),
  school                text not null,
  community_id          uuid references communities(id),
  semester              text not null,
  title                 text not null,
  measure_unit          text,
  baseline_value        numeric,
  target_value          numeric,
  current_value         numeric,
  due_date              date,
  status                text not null default 'active' check (status in ('active','achieved','missed')),
  category              text not null default 'academic' check (category in ('academic','teacherSupport','knowledgeSharing')),
  created_by            uuid references profiles(id),
  created_by_name       text,
  principal_status      text check (principal_status in ('approved','returned')),
  principal_rating      int check (principal_rating between 0 and 100),
  principal_note        text,
  principal_reviewed_at timestamptz,
  assigned_member_ids   jsonb default '[]'::jsonb,
  evidence_files        jsonb default '[]'::jsonb,
  created_at            timestamptz default now(),
  updated_at            timestamptz default now()
);

-- بنك تبادل الخبرات
create table practice_shares (
  id                    uuid primary key default gen_random_uuid(),
  school                text not null,
  community_id          uuid references communities(id),
  created_by            uuid references profiles(id),
  created_by_name       text,
  category              text not null default 'teacherSupport' check (category in ('academic','teacherSupport','knowledgeSharing')),
  title                 text not null,
  description           text,
  attachment_note       text,
  attachments           jsonb default '[]'::jsonb,
  status                text not null default 'pending' check (status in ('pending','approved','returned')),
  principal_rating      int check (principal_rating between 0 and 100),
  principal_note        text,
  principal_reviewed_at timestamptz,
  created_at            timestamptz default now(),
  updated_at            timestamptz default now()
);

-- بيانات الطلاب
create table students (
  id                  uuid primary key default gen_random_uuid(),
  school              text not null,
  created_by          uuid references profiles(id),
  created_by_name     text,
  full_name           text not null,
  grade               text,
  section             text,
  national_id         text,
  notes               text,
  assigned_teacher_ids jsonb default '[]'::jsonb,
  created_at          timestamptz default now()
);

-- جداول الزيارات التبادلية
create table visit_schedules (
  id              uuid primary key default gen_random_uuid(),
  school          text not null,
  community_id    uuid references communities(id),
  created_by      uuid references profiles(id),
  created_by_name text,
  status          text not null default 'sent' check (status in ('sent')),
  rows            jsonb default '[]'::jsonb,
  created_at      timestamptz default now()
);

create table push_subscriptions (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid references profiles(id) on delete cascade not null,
  school       text,
  subscription jsonb not null,
  created_at   timestamptz default now()
);
alter table push_subscriptions enable row level security;
create policy "own_push" on push_subscriptions
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ── 4. الدوال المساعدة (تقرأ دور/مدرسة المستخدم الحالي) ──────
create or replace function my_role()
returns text language sql security definer stable as $$
  select role from profiles where id = auth.uid()
$$;

create or replace function my_school()
returns text language sql security definer stable as $$
  select school from profiles where id = auth.uid()
$$;

-- ── 5. تفعيل Row Level Security على جميع الجداول ─────────────
alter table profiles         enable row level security;
alter table communities      enable row level security;
alter table notifications    enable row level security;
alter table submissions      enable row level security;
alter table tasks            enable row level security;
alter table app_settings     enable row level security;
alter table indicator_status enable row level security;
alter table site_settings    enable row level security;
alter table plc_goals        enable row level security;
alter table practice_shares  enable row level security;
alter table students         enable row level security;
alter table visit_schedules  enable row level security;

-- ── 6. سياسات الأمان (RLS Policies) ──────────────────────────

-- profiles
create policy "profiles_select" on profiles
  for select using ( id = auth.uid() or my_role() = 'admin' or school = my_school() );

-- فقط مدير النظام يستطيع إضافة مستخدمين جدد
-- (حساب admin الأول يُضاف يدوياً عبر SQL Editor — انظر الخطوة 7 أدناه)
create policy "profiles_insert" on profiles
  for insert with check ( my_role() = 'admin' );

create policy "profiles_update" on profiles
  for update using (
    id = auth.uid() or my_role() = 'admin'
    or (my_role() = 'coordinator' and role = 'teacher' and school = my_school())
  ) with check (
    id = auth.uid() or my_role() = 'admin'
    or (my_role() = 'coordinator' and role = 'teacher' and school = my_school())
  );

create policy "profiles_delete" on profiles
  for delete using ( my_role() = 'admin' );

-- communities
create policy "communities_select" on communities
  for select using ( school = my_school() or my_role() = 'admin' );
create policy "communities_write" on communities
  for all using ( my_role() = 'admin' ) with check ( my_role() = 'admin' );

-- notifications
create policy "notifications_select" on notifications
  for select using ( school = my_school() or my_role() = 'admin' );
create policy "notifications_insert" on notifications
  for insert with check ( school = my_school() or my_role() = 'admin' );
create policy "notifications_update" on notifications
  for update using ( school = my_school() or my_role() = 'admin' )
  with check ( school = my_school() or my_role() = 'admin' );

-- submissions
create policy "submissions_all" on submissions
  for all using ( school = my_school() or my_role() = 'admin' )
  with check ( school = my_school() or my_role() = 'admin' );

-- tasks
create policy "tasks_all" on tasks
  for all using ( school = my_school() or my_role() = 'admin' )
  with check ( school = my_school() or my_role() = 'admin' );

-- app_settings
create policy "app_settings_all" on app_settings
  for all using ( school = my_school() or my_role() = 'admin' )
  with check ( school = my_school() or my_role() = 'admin' );

-- indicator_status
create policy "indicator_status_all" on indicator_status
  for all using ( school = my_school() or my_role() = 'admin' )
  with check ( school = my_school() or my_role() = 'admin' );

-- site_settings
create policy "site_settings_select" on site_settings
  for select using ( true );
create policy "site_settings_write" on site_settings
  for all using ( my_role() = 'admin' ) with check ( my_role() = 'admin' );

-- plc_goals
create policy "plc_goals_all" on plc_goals
  for all using ( school = my_school() or my_role() = 'admin' )
  with check ( school = my_school() or my_role() = 'admin' );

-- practice_shares
create policy "practice_shares_all" on practice_shares
  for all using ( school = my_school() or my_role() = 'admin' )
  with check ( school = my_school() or my_role() = 'admin' );

-- students
create policy "students_all" on students
  for all using ( school = my_school() or my_role() = 'admin' )
  with check ( school = my_school() or my_role() = 'admin' );

-- visit_schedules
create policy "visit_schedules_all" on visit_schedules
  for all using ( school = my_school() or my_role() = 'admin' )
  with check ( school = my_school() or my_role() = 'admin' );

-- ── 7. إنشاء حساب مدير النظام (admin) ──────────────────────
--
--  الخطوات (بعد تشغيل كل ما فوق):
--
--  أ) اذهب إلى: Authentication > Users > Add user
--     البريد الإلكتروني : admin@nasmo.app
--     كلمة المرور       : اختر كلمة مرور قوية (أو 1234 للتجربة)
--     ✅ فعّل "Auto Confirm User"
--     ثم اضغط "Create User" وانسخ الـ UUID الذي يظهر.
--
--  ب) عُد إلى SQL Editor وشغّل الأمر التالي بعد تبديل <UUID-هنا>:
--
-- insert into profiles (id, username, full_name, role, school)
-- values (
--   '<UUID-هنا>',
--   'admin',
--   'مدير نظام المنصة',
--   'admin',
--   'المدرسة'
-- );
--
-- ============================================================

-- =========================================================
-- تحليلات الاختبارات (حفظ دائم لتحليل المعلم/المنسق)
-- =========================================================
create table if not exists exam_analyses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  school text,
  subject text default '',
  term text default '',
  max_score int default 40,
  rows jsonb default '[]'::jsonb,
  saved_at timestamptz default now()
);
alter table exam_analyses add column if not exists user_id uuid references profiles(id) on delete cascade;
alter table exam_analyses add column if not exists school text;
alter table exam_analyses add column if not exists subject text default '';
alter table exam_analyses add column if not exists term text default '';
alter table exam_analyses add column if not exists max_score int default 40;
alter table exam_analyses add column if not exists rows jsonb default '[]'::jsonb;
alter table exam_analyses add column if not exists saved_at timestamptz default now();
alter table exam_analyses enable row level security;
drop policy if exists "exam_analyses_own" on exam_analyses;
create policy "exam_analyses_own" on exam_analyses for all
  using ( user_id = auth.uid() or my_role() in ('admin','super_admin') )
  with check ( user_id = auth.uid() );

-- =========================================================
-- الكنترول الورقي (لمدير النظام في مدرسته ومن يُضاف إليه)
-- =========================================================
create table if not exists exam_control (
  id uuid primary key default gen_random_uuid(),
  school text not null,
  kind text not null check (kind in ('base','pledge','sample','daily')),
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);
create index if not exists exam_control_school_idx on exam_control (school, updated_at desc);
alter table exam_control enable row level security;
drop policy if exists "exam_control_admin" on exam_control;
create policy "exam_control_admin" on exam_control for all using ( my_role() = 'admin' and school = my_school() ) with check ( my_role() = 'admin' and school = my_school() );
-- حسابات إضافية يُسمح لها بالكنترول الورقي مع مدير النظام. لإضافة حساب:
--   insert into exam_control_members (user_id) select id from profiles where username = 'اسم المستخدم';
create table if not exists exam_control_members (
  user_id uuid primary key references profiles(id) on delete cascade,
  created_at timestamptz default now()
);
alter table exam_control_members enable row level security;
drop policy if exists "exam_control_members_select" on exam_control_members;
create policy "exam_control_members_select" on exam_control_members for select using ( user_id = auth.uid() or my_role() = 'admin' );
drop policy if exists "exam_control_members_admin" on exam_control_members;
create policy "exam_control_members_admin" on exam_control_members for all using ( my_role() = 'admin' and exists (select 1 from profiles p where p.id = user_id and p.school = my_school()) ) with check ( my_role() = 'admin' and exists (select 1 from profiles p where p.id = user_id and p.school = my_school()) );
drop policy if exists "exam_control_member" on exam_control;
create policy "exam_control_member" on exam_control for all using ( school = my_school() and exists (select 1 from exam_control_members m where m.user_id = auth.uid()) ) with check ( school = my_school() and exists (select 1 from exam_control_members m where m.user_id = auth.uid()) );

-- منع تغيير الدور أو المدرسة: الدور لمدير النظام فقط (دون super_admin)، والمدرسة للسوبر أدمن
create or replace function public.guard_profile_role() returns trigger language plpgsql set search_path = public as $$
declare r text;
begin
  if current_user not in ('authenticated','anon') then return new; end if;
  r := coalesce(my_role(), '');
  if r = 'super_admin' then return new; end if;
  if tg_op = 'INSERT' then
    if new.role = 'super_admin' and not exists (select 1 from profiles p where p.id = new.id and p.role = 'super_admin') then
      raise exception 'لا تملك صلاحية تعيين هذا الدور.' using errcode = '42501';
    end if;
    return new;
  end if;
  if new.id is distinct from old.id or new.school is distinct from old.school then
    raise exception 'لا تملك صلاحية تغيير مدرسة الحساب.' using errcode = '42501';
  end if;
  if new.role is distinct from old.role and (r <> 'admin' or new.role = 'super_admin' or old.role = 'super_admin') then
    raise exception 'لا تملك صلاحية تغيير دور الحساب.' using errcode = '42501';
  end if;
  return new;
end $$;
drop trigger if exists guard_profile_role on profiles;
create trigger guard_profile_role before insert or update on profiles for each row execute function public.guard_profile_role();

-- سرية الحالات الإرشادية: المدير، والمرشد لحالاته، والمُحيل لإحالاته فقط
create or replace function public.guard_counseling_case() returns trigger language plpgsql set search_path = public as $$
declare k text[] := array['rec_status','rec_return_note','updated_at']; ids uuid[];
begin
  if tg_op = 'INSERT' then
    if new.referred_by_id is null then
      select array_agg(id) into ids from profiles where school = new.school and full_name = new.referred_by_name;
      if array_length(ids, 1) = 1 then new.referred_by_id := ids[1]; end if;
    end if;
    return new;
  end if;
  if current_user in ('authenticated','anon') and coalesce(my_role(),'') not in ('admin','super_admin')
     and old.counselor_id is distinct from auth.uid() and (to_jsonb(new) - k) is distinct from (to_jsonb(old) - k) then
    raise exception 'يحق للمُحيل الرد على توصية المرشد فقط.' using errcode = '42501';
  end if;
  return new;
end $$;
drop trigger if exists guard_counseling_case on counseling_cases;
create trigger guard_counseling_case before insert or update on counseling_cases for each row execute function public.guard_counseling_case();
drop policy if exists "cc_all" on counseling_cases;
drop policy if exists "counseling_cases_school" on counseling_cases;
drop policy if exists "counseling_cases_all" on counseling_cases;
drop policy if exists "counseling_cases_select" on counseling_cases;
drop policy if exists "counseling_cases_insert" on counseling_cases;
drop policy if exists "counseling_cases_update" on counseling_cases;
drop policy if exists "counseling_cases_delete" on counseling_cases;
drop policy if exists "counseling_cases_admin" on counseling_cases;
create policy "counseling_cases_admin" on counseling_cases for all using ( my_role() = 'super_admin' or (my_role() = 'admin' and school = my_school()) ) with check ( my_role() = 'super_admin' or (my_role() = 'admin' and school = my_school()) );
create policy "counseling_cases_select" on counseling_cases for select using ( school = my_school() and (counselor_id = auth.uid() or referred_by_id = auth.uid()) );
create policy "counseling_cases_insert" on counseling_cases for insert with check ( school = my_school() and (referred_by_id = auth.uid() or (my_role() = 'counselor' and counselor_id = auth.uid())) );
create policy "counseling_cases_update" on counseling_cases for update using ( school = my_school() and (counselor_id = auth.uid() or referred_by_id = auth.uid()) ) with check ( school = my_school() and (counselor_id = auth.uid() or referred_by_id = auth.uid()) );
create policy "counseling_cases_delete" on counseling_cases for delete using ( school = my_school() and my_role() = 'counselor' and counselor_id = auth.uid() );
update counseling_cases c set referred_by_id = p.id from profiles p where c.referred_by_id is null and p.school = c.school and p.full_name = c.referred_by_name and (select count(*) from profiles q where q.school = c.school and q.full_name = c.referred_by_name) = 1;
-- بيانات الطلاب: القراءة لمنسوبي المدرسة، والإضافة والتعديل والحذف للمدير فقط
drop policy if exists "students_all" on students;
drop policy if exists "students_select" on students;
create policy "students_select" on students for select using ( school = my_school() or my_role() = 'super_admin' );
drop policy if exists "students_admin" on students;
create policy "students_admin" on students for all using ( my_role() = 'super_admin' or (my_role() = 'admin' and school = my_school()) ) with check ( my_role() = 'super_admin' or (my_role() = 'admin' and school = my_school()) );

-- مستويات الوصول للكنترول الورقي: full كل النوافذ، limited جدول الاختبارات (قراءة) والتعهدات والتقرير اليومي
alter table exam_control_members add column if not exists scope text;
update exam_control_members set scope = 'full' where scope is null;
alter table exam_control_members alter column scope set default 'limited', alter column scope set not null;
alter table exam_control_members drop constraint if exists exam_control_members_scope_check;
alter table exam_control_members add constraint exam_control_members_scope_check check (scope in ('full','limited'));
alter table exam_control add column if not exists created_by uuid default auth.uid();
create or replace function public.my_control_scope() returns text language sql stable security definer set search_path = public as $$ select scope from exam_control_members where user_id = auth.uid() $$;
drop policy if exists "exam_control_member" on exam_control;
create policy "exam_control_member" on exam_control for all using ( school = my_school() and my_control_scope() = 'full' ) with check ( school = my_school() and my_control_scope() = 'full' );
drop policy if exists "exam_control_limited_select" on exam_control;
create policy "exam_control_limited_select" on exam_control for select using ( school = my_school() and my_control_scope() = 'limited' and kind in ('base','pledge','daily') );
drop policy if exists "exam_control_limited_insert" on exam_control;
create policy "exam_control_limited_insert" on exam_control for insert with check ( school = my_school() and my_control_scope() = 'limited' and kind in ('pledge','daily') );
drop policy if exists "exam_control_limited_update" on exam_control;
create policy "exam_control_limited_update" on exam_control for update using ( school = my_school() and my_control_scope() = 'limited' and kind in ('pledge','daily') ) with check ( school = my_school() and my_control_scope() = 'limited' and kind in ('pledge','daily') );
drop policy if exists "exam_control_limited_delete" on exam_control;
create policy "exam_control_limited_delete" on exam_control for delete using ( school = my_school() and my_control_scope() = 'limited' and kind in ('pledge','daily') and created_by = auth.uid() );
create or replace function public.exam_control_keep_creator() returns trigger language plpgsql set search_path = public as $$ begin if auth.uid() is not null then if tg_op = 'INSERT' then new.created_by := auth.uid(); else new.created_by := old.created_by; end if; end if; return new; end $$;
drop trigger if exists exam_control_keep_creator on exam_control;
create trigger exam_control_keep_creator before insert or update on exam_control for each row execute function public.exam_control_keep_creator();

-- كشف أرقام الجلوس واللجان: خاص بالكنترول الورقي ولا يمس جدول الطلاب
alter table exam_control drop constraint if exists exam_control_kind_check;
alter table exam_control add constraint exam_control_kind_check check (kind in ('base','pledge','sample','daily','seats','envelope'));
drop policy if exists "exam_control_limited_select" on exam_control;
create policy "exam_control_limited_select" on exam_control for select using ( school = my_school() and my_control_scope() = 'limited' and kind in ('base','seats','pledge','daily') );

-- شاشة العرض: حساب يقرأ جدول المتابعة فقط (لا أسماء طلاب) لتشغيله على التلفزيون
alter table exam_control_members drop constraint if exists exam_control_members_scope_check;
alter table exam_control_members add constraint exam_control_members_scope_check check (scope in ('full','limited','screen'));
drop policy if exists "exam_control_screen_select" on exam_control;
create policy "exam_control_screen_select" on exam_control for select using ( school = my_school() and my_control_scope() = 'screen' and kind = 'base' );

-- متابعة الاختبارات للمدير والوكيل: قراءة دون السجل المدني، واعتماد بالتوقيع لا يكتبه غيرهما
alter table exam_control drop constraint if exists exam_control_kind_check;
alter table exam_control add constraint exam_control_kind_check check (kind in ('base','pledge','sample','daily','seats','envelope','approval'));
create unique index if not exists exam_control_approval_day on exam_control (school, (payload->>'date')) where kind = 'approval';
drop policy if exists "exam_control_approval_insert" on exam_control;
create policy "exam_control_approval_insert" on exam_control as restrictive for insert with check ( kind <> 'approval' );
drop policy if exists "exam_control_approval_update" on exam_control;
create policy "exam_control_approval_update" on exam_control as restrictive for update using ( kind <> 'approval' ) with check ( kind <> 'approval' );
drop policy if exists "exam_control_approval_delete" on exam_control;
create policy "exam_control_approval_delete" on exam_control as restrictive for delete using ( kind <> 'approval' );
create or replace function public.exam_follow(p_seats boolean default false) returns jsonb language plpgsql stable security definer set search_path = public as $$ begin if coalesce(my_role(),'') not in ('principal','vice_principal') or my_school() is null then raise exception 'غير مصرح' using errcode = '42501'; end if; return coalesce((select jsonb_agg(jsonb_build_object('id', e.id, 'kind', e.kind, 'updated_at', e.updated_at, 'payload', case e.kind when 'pledge' then jsonb_build_object('type', e.payload->'type', 'student', e.payload->'student', 'seat', e.payload->'seat', 'grade', e.payload->'grade', 'section', e.payload->'section', 'subject', e.payload->'subject', 'date', e.payload->'date', 'period', e.payload->'period') when 'seats' then e.payload || jsonb_build_object('list', coalesce((select jsonb_agg(jsonb_build_array(x->0, '', x->2, x->3, '') order by n) from jsonb_array_elements(e.payload->'list') with ordinality t(x, n)), '[]'::jsonb)) else e.payload end) order by e.updated_at desc) from exam_control e where e.school = my_school() and (e.kind in ('base','daily','envelope','pledge','approval') or (p_seats and e.kind = 'seats'))), '[]'::jsonb); end $$;
create or replace function public.exam_approve(p_date text, p_strokes jsonb, p_keys jsonb) returns jsonb language plpgsql security definer set search_path = public as $$ declare me profiles; r exam_control; begin select * into me from profiles where id = auth.uid(); if me.id is null or me.role not in ('principal','vice_principal') or me.school is null then raise exception 'غير مصرح' using errcode = '42501'; end if; if p_date is null or p_date !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'تاريخ غير صحيح'; end if; if p_strokes is null or jsonb_typeof(p_strokes) = 'null' then delete from exam_control where school = me.school and kind = 'approval' and payload->>'date' = p_date and (me.role = 'principal' or payload->'sign'->>'by' = me.id::text); if not found then raise exception 'لا يوجد اعتماد يمكنك إلغاؤه'; end if; return null; end if; if jsonb_typeof(p_strokes) <> 'array' or jsonb_array_length(p_strokes) = 0 or jsonb_typeof(p_keys) is distinct from 'object' or length(p_strokes::text) + length(p_keys::text) > 200000 then raise exception 'توقيع غير صحيح'; end if; insert into exam_control (id, school, kind, payload, updated_at) values (gen_random_uuid(), me.school, 'approval', jsonb_build_object('date', p_date, 'keys', p_keys, 'sign', jsonb_build_object('s', p_strokes, 'name', me.full_name, 'role', me.role, 'by', me.id, 'at', now())), now()) on conflict (school, (payload->>'date')) where kind = 'approval' do update set payload = excluded.payload, updated_at = now() returning * into r; return jsonb_build_object('id', r.id, 'kind', r.kind, 'updated_at', r.updated_at, 'payload', r.payload); end $$;
revoke all on function public.exam_follow(boolean) from public, anon;
revoke all on function public.exam_approve(text, jsonb, jsonb) from public, anon;
grant execute on function public.exam_follow(boolean) to authenticated;
grant execute on function public.exam_approve(text, jsonb, jsonb) to authenticated;

-- صور توثيق حالات الغش في الكنترول الورقي: يراها من له الكنترول الورقي فقط، وتُحذف مع حذف التعهد، وما لم يُحفظ في تعهد يُحذف بعد 7 أيام
create table if not exists exam_photos ( id uuid primary key, pledge_id uuid not null, school text not null, img text not null check (img like 'data:image/jpeg;base64,%' and length(img) < 3000000), created_at timestamptz not null default now(), created_by uuid default auth.uid() );
create index if not exists exam_photos_pledge_idx on exam_photos (pledge_id);
create index if not exists exam_photos_created_idx on exam_photos (created_at);
alter table exam_photos enable row level security;
revoke all on exam_photos from anon;
drop policy if exists "exam_photos_admin" on exam_photos;
create policy "exam_photos_admin" on exam_photos for all using ( my_role() = 'admin' and school = my_school() ) with check ( my_role() = 'admin' and school = my_school() );
drop policy if exists "exam_photos_member_select" on exam_photos;
create policy "exam_photos_member_select" on exam_photos for select using ( school = my_school() and my_control_scope() in ('full','limited') );
drop policy if exists "exam_photos_member_insert" on exam_photos;
create policy "exam_photos_member_insert" on exam_photos for insert with check ( school = my_school() and my_control_scope() in ('full','limited') and created_by = auth.uid() );
create or replace function public.exam_photos_drop() returns trigger language plpgsql security definer set search_path = public as $$ begin delete from exam_photos where pledge_id = old.id; return null; end $$;
drop trigger if exists exam_photos_drop on exam_control;
create trigger exam_photos_drop after delete on exam_control for each row when (old.kind = 'pledge') execute function public.exam_photos_drop();
create or replace function public.exam_photos_sweep() returns trigger language plpgsql security definer set search_path = public as $$ begin delete from exam_photos p where p.created_at < now() - interval '7 days' and not exists (select 1 from exam_control e where e.id = p.pledge_id and e.payload->'photos' ? p.id::text); return null; end $$;
drop trigger if exists exam_photos_sweep on exam_photos;
create trigger exam_photos_sweep after insert on exam_photos for each statement execute function public.exam_photos_sweep();
revoke all on function public.exam_photos_drop() from public, anon, authenticated;
revoke all on function public.exam_photos_sweep() from public, anon, authenticated;

-- طلبات اللجان بين مراقبي الممرات والكنترول: لا قراءة ولا كتابة مباشرة، بل بالدوال الثلاث وحدها
create table if not exists exam_requests ( id uuid primary key, school text not null, kind text not null check (kind in ('request','notice')), day date not null, status text not null default 'sent' check (status in ('sent','got','way','done','cancel')), data jsonb not null default '{}'::jsonb, created_by uuid not null, created_name text not null default '', created_at timestamptz not null default now(), got_name text, got_at timestamptz, way_at timestamptz, done_name text, done_at timestamptz, reply jsonb, seen jsonb not null default '{}'::jsonb );
create index if not exists exam_requests_day_idx on exam_requests (school, day);
alter table exam_requests enable row level security;
revoke all on exam_requests from public, anon, authenticated;
create or replace function public.exam_requests_scope() returns text language sql stable security definer set search_path = public as $$ select case when my_role() = 'admin' then 'full' else (select scope from exam_control_members where user_id = auth.uid()) end $$;
create or replace function public.exam_requests_feed(p_day date default null) returns jsonb language plpgsql stable security definer set search_path = public as $$ declare sc text := exam_requests_scope(); d date := coalesce(p_day, (now() at time zone 'Asia/Riyadh')::date); begin if sc is null or sc not in ('full','limited') or my_school() is null then raise exception 'غير مصرح' using errcode = '42501'; end if; return jsonb_build_object('now', now(), 'day', d, 'rows', coalesce((select jsonb_agg(case when sc = 'full' then to_jsonb(r) else to_jsonb(r) || jsonb_build_object('seen', case when r.seen ? auth.uid()::text then jsonb_build_object(auth.uid()::text, r.seen->(auth.uid()::text)) else '{}'::jsonb end) end order by r.created_at desc) from exam_requests r where r.school = my_school() and r.day = d and (sc = 'full' or r.kind = 'notice' or r.created_by = auth.uid())), '[]'::jsonb)); end $$;
create or replace function public.exam_requests_send(p_id uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = public as $$ declare sc text := exam_requests_scope(); me profiles; r exam_requests; k text := coalesce(p->>'kind','request'); d jsonb; q int; begin select * into me from profiles where id = auth.uid(); if sc is null or sc not in ('full','limited') or me.school is null or k not in ('request','notice') or (k = 'notice' and sc <> 'full') then raise exception 'غير مصرح' using errcode = '42501'; end if; if p_id is null then raise exception 'طلب غير صحيح'; end if; q := case when p->>'qty' ~ '^\d{1,2}$' then (p->>'qty')::int end; d := jsonb_strip_nulls(jsonb_build_object('item', nullif(left(btrim(p->>'item'),60),''), 'hall', nullif(left(btrim(p->>'hall'),40),''), 'place', nullif(left(btrim(p->>'place'),20),''), 'wing', nullif(left(btrim(p->>'wing'),40),''), 'grade', nullif(left(btrim(p->>'grade'),40),''), 'subject', nullif(left(btrim(p->>'subject'),60),''), 'seat', nullif(left(btrim(p->>'seat'),12),''), 'note', nullif(left(btrim(p->>'note'),200),''), 'qty', q, 'urgent', case when p->>'urgent' = 'true' then true end)); if (k = 'request' and (d->>'item' is null or d->>'hall' is null)) or (k = 'notice' and d->>'note' is null) then raise exception 'الطلب ناقص'; end if; if (select count(*) from exam_requests where created_by = me.id and created_at > now() - interval '1 day') >= 300 then raise exception 'تجاوزت عدد الطلبات المسموح اليوم'; end if; insert into exam_requests (id, school, kind, day, data, created_by, created_name, status, got_name, got_at) values (p_id, me.school, k, (now() at time zone 'Asia/Riyadh')::date, d, me.id, me.full_name, case when k = 'request' and sc = 'full' then 'got' else 'sent' end, case when k = 'request' and sc = 'full' then me.full_name end, case when k = 'request' and sc = 'full' then now() end) on conflict (id) do nothing; select * into r from exam_requests where id = p_id and created_by = me.id; if not found then raise exception 'طلب غير صحيح'; end if; return jsonb_build_object('row', to_jsonb(r), 'to', coalesce((select jsonb_agg(u.id) from (select m.user_id as id from exam_control_members m join profiles f on f.id = m.user_id where f.school = me.school and m.scope = case when k = 'notice' then 'limited' else 'full' end union select f.id from profiles f where k = 'request' and f.school = me.school and f.role = 'admin') u where u.id <> me.id), '[]'::jsonb)); end $$;
create or replace function public.exam_requests_act(p_id uuid, p_act text, p_text text default null) returns jsonb language plpgsql security definer set search_path = public as $$ declare sc text := exam_requests_scope(); me profiles; r exam_requests; own boolean; begin select * into me from profiles where id = auth.uid(); if sc is null or sc not in ('full','limited') or me.school is null then raise exception 'غير مصرح' using errcode = '42501'; end if; select * into r from exam_requests where id = p_id and school = me.school for update; if not found then raise exception 'لم يعد هذا الطلب موجودًا'; end if; own := r.created_by = me.id; if p_act = 'seen' and r.kind = 'notice' then update exam_requests set seen = seen || jsonb_build_object(me.id::text, jsonb_build_object('name', me.full_name, 'at', now())) where id = p_id and not seen ? me.id::text; elsif p_act = 'drop' and my_role() = 'admin' then delete from exam_requests where id = p_id; return jsonb_build_object('row', null, 'to', '[]'::jsonb); elsif r.kind = 'request' and p_act = 'got' and sc = 'full' then update exam_requests set status = 'got', got_name = me.full_name, got_at = now() where id = p_id and status = 'sent'; elsif r.kind = 'request' and p_act = 'way' and sc = 'full' then update exam_requests set status = 'way', way_at = now(), got_name = coalesce(got_name, me.full_name), got_at = coalesce(got_at, now()) where id = p_id and status in ('sent','got'); elsif r.kind = 'request' and p_act = 'reply' and sc = 'full' and nullif(btrim(p_text),'') is not null then update exam_requests set reply = jsonb_build_object('text', left(btrim(p_text),200), 'name', me.full_name, 'at', now()), status = case when status = 'sent' then 'got' else status end, got_name = coalesce(got_name, me.full_name), got_at = coalesce(got_at, now()) where id = p_id; elsif r.kind = 'request' and p_act = 'done' and (sc = 'full' or own) then update exam_requests set status = 'done', done_name = me.full_name, done_at = now() where id = p_id and status in ('sent','got','way'); elsif r.kind = 'request' and p_act = 'cancel' and own then update exam_requests set status = 'cancel', done_name = me.full_name, done_at = now() where id = p_id and status in ('sent','got'); else raise exception 'غير مصرح' using errcode = '42501'; end if; select * into r from exam_requests where id = p_id; return jsonb_build_object('row', case when sc = 'full' then to_jsonb(r) else to_jsonb(r) || jsonb_build_object('seen', case when r.seen ? me.id::text then jsonb_build_object(me.id::text, r.seen->(me.id::text)) else '{}'::jsonb end) end, 'to', case when own or r.kind = 'notice' then '[]'::jsonb else jsonb_build_array(r.created_by) end); end $$;
revoke all on function public.exam_requests_scope() from public, anon, authenticated;
revoke all on function public.exam_requests_feed(date) from public, anon;
revoke all on function public.exam_requests_send(uuid, jsonb) from public, anon;
revoke all on function public.exam_requests_act(uuid, text, text) from public, anon;
grant execute on function public.exam_requests_feed(date) to authenticated;
grant execute on function public.exam_requests_send(uuid, jsonb) to authenticated;
grant execute on function public.exam_requests_act(uuid, text, text) to authenticated;
