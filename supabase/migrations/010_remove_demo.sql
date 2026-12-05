-- Remove the seeded sample events and everything that kept them fresh.
-- Run once in the Supabase SQL editor after 009_host_photo_on_events.sql.
-- (schema.sql already reflects this for fresh setups.)
-- Events posted from real accounts are not touched.

-- Stop the daily time refresh (only exists if pg_cron was enabled).
do $$
begin
  perform cron.unschedule('refresh-demo-events');
exception when others then
  raise notice 'No scheduled demo refresh to remove (%).', sqlerrm;
end;
$$;

drop function if exists public.refresh_demo_events();

-- Seeded events are the ones with no host account. Their saves, RSVPs, host messages and
-- reports are deleted with them (on delete cascade).
delete from public.events where organizer_id is null;

-- The view selects e.*, so it has to be dropped before the seed-only columns can go.
drop view if exists public.events_with_counts;

alter table public.events drop column if exists seed_start_offset;
alter table public.events drop column if exists seed_end_offset;

create view public.events_with_counts as
  select
    e.*,
    (
      select count(*)::int
      from public.event_responses r
      where r.event_id = e.id and r.status in ('interested', 'going')
    ) as interested_count,
    (
      select count(*)::int
      from public.event_responses r
      where r.event_id = e.id and r.status = 'going'
    ) as going_count,
    (select p.avatar_path from public.profiles p where p.id = e.organizer_id) as organizer_avatar_path
  from public.events e
  where public.is_cornell();

revoke all on public.events_with_counts from anon, public;
grant select on public.events_with_counts to authenticated;
