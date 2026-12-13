-- Content, feedback, admins and the assistant's daily limit.
create table public.admins (
  user_id uuid primary key references auth.users (id) on delete cascade
);
alter table public.admins enable row level security;
create policy "see own admin row" on public.admins
  for select to authenticated using ((select auth.uid()) = user_id);
revoke all on public.admins from anon, authenticated;
grant select on public.admins to authenticated;

create table public.content (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('article', 'tip', 'announcement')),
  category text not null default 'care',
  title_ar text not null, title_en text not null default '',
  body_ar text not null, body_en text not null default '',
  published boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.content enable row level security;
create policy "read published" on public.content
  for select to anon, authenticated using (published);
create policy "admins manage" on public.content
  for all to authenticated
  using (exists (select 1 from public.admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from public.admins a where a.user_id = (select auth.uid())));
revoke all on public.content from anon, authenticated;
grant select on public.content to anon;
grant select, insert, update, delete on public.content to authenticated;

create table public.feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind text not null check (kind in ('problem', 'idea', 'content', 'crash')),
  message text not null check (length(message) between 1 and 2000),
  status text not null default 'new' check (status in ('new', 'done')),
  created_at timestamptz not null default now()
);
alter table public.feedback enable row level security;
create policy "send own" on public.feedback
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "admins read" on public.feedback
  for select to authenticated
  using (exists (select 1 from public.admins a where a.user_id = (select auth.uid())));
create policy "admins update" on public.feedback
  for update to authenticated
  using (exists (select 1 from public.admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from public.admins a where a.user_id = (select auth.uid())));
revoke all on public.feedback from anon, authenticated;
grant insert (kind, message), select, update (status) on public.feedback to authenticated;

-- Written only through take_ai_credit(), so users cannot reset their count.
create table public.ai_usage (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null default current_date,
  count int not null default 1,
  primary key (user_id, day)
);
alter table public.ai_usage enable row level security;
revoke all on public.ai_usage from anon, authenticated;

create function public.take_ai_credit() returns boolean
  language plpgsql security definer set search_path = ''
  as $$
declare used int;
begin
  if auth.uid() is null then return false; end if;
  insert into public.ai_usage (user_id) values (auth.uid())
    on conflict (user_id, day) do update set count = public.ai_usage.count + 1
    returning count into used;
  return used <= 20;
end $$;
revoke all on function public.take_ai_credit() from public, anon;
grant execute on function public.take_ai_credit() to authenticated;
