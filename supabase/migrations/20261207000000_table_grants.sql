-- Newer hosted projects do not grant API roles access to new tables by default. These match the
-- row level security policies, which still decide who may touch which rows. Nothing for `anon`.
grant select, insert, delete on public.data_exports to authenticated;
grant select, insert, update, delete on public.business_reviews to authenticated;
grant select, insert on public.ai_usage to authenticated;
