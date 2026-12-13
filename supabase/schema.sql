-- Run once in Supabase Dashboard > SQL Editor.
create table public.backups (
  user_id uuid primary key default auth.uid()
    references auth.users (id) on delete cascade,
  payload text not null check (length(payload) < 5000000), -- encrypted on the phone
  updated_at timestamptz not null default now()
);

alter table public.backups enable row level security;

create policy "own backup only" on public.backups
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

revoke all on public.backups from anon, authenticated;
grant select, insert, update, delete on public.backups to authenticated;

-- Lets a signed-in user delete her own account (the backup cascades).
create function public.delete_my_account() returns void
  language sql security definer set search_path = ''
  as $$ delete from auth.users where id = auth.uid() $$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
