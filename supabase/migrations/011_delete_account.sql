-- Let people delete their own account.
-- Run once in the Supabase SQL editor after 010_remove_demo.sql.
-- (schema.sql already includes this for fresh setups.)

-- Deletes the caller's sign-in. Everything tied to it goes too (on delete cascade): their
-- profile, events they host (with those events' RSVPs, updates and reports), and their own
-- saves, RSVPs and reports. Runs with elevated rights because auth.users isn't writable by
-- signed-in users, and only ever touches the caller's own row.
create or replace function public.delete_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'You need to be signed in to delete your account.' using errcode = 'P0001';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;

revoke execute on function public.delete_account() from anon, public;
grant execute on function public.delete_account() to authenticated;
