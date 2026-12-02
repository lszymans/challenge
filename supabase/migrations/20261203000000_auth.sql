-- Login: replace the dev-only open access with access for signed-in Customer Success staff.
--
-- The role lives in app_metadata, which only the Auth admin API can write (users can edit their
-- own user_metadata, so it must never grant access). Accounts are created by seed-users.sh.
-- By design every staff member can read and write all rows, so AMs can cover for each other.

create function public.is_cs_staff() returns boolean
language sql stable as $$
  select coalesce(
    auth.jwt() -> 'app_metadata' ->> 'role' in ('account_manager', 'head_of_cs'),
    false
  );
$$;

drop policy "dev anon all data_exports" on public.data_exports;
drop policy "dev anon all business_reviews" on public.business_reviews;
drop policy "dev anon read cs4 buckets" on storage.objects;
drop policy "dev anon insert cs4 buckets" on storage.objects;
drop policy "dev anon update cs4 buckets" on storage.objects;

create policy "staff read data_exports" on public.data_exports
  for select to authenticated using (public.is_cs_staff());
create policy "staff insert data_exports" on public.data_exports
  for insert to authenticated with check (public.is_cs_staff());
-- Needed to roll back an export whose files failed to upload.
create policy "staff delete data_exports" on public.data_exports
  for delete to authenticated using (public.is_cs_staff());

create policy "staff read business_reviews" on public.business_reviews
  for select to authenticated using (public.is_cs_staff());
create policy "staff insert business_reviews" on public.business_reviews
  for insert to authenticated with check (public.is_cs_staff());
create policy "staff update business_reviews" on public.business_reviews
  for update to authenticated using (public.is_cs_staff()) with check (public.is_cs_staff());
-- Approved reviews are the record of what was shared with the customer.
create policy "staff delete draft business_reviews" on public.business_reviews
  for delete to authenticated using (public.is_cs_staff() and status = 'draft');

create policy "staff read cs4 buckets" on storage.objects
  for select to authenticated
  using (bucket_id in ('exports', 'review-reports') and public.is_cs_staff());
create policy "staff insert cs4 buckets" on storage.objects
  for insert to authenticated
  with check (bucket_id in ('exports', 'review-reports') and public.is_cs_staff());
create policy "staff update cs4 buckets" on storage.objects
  for update to authenticated
  using (bucket_id in ('exports', 'review-reports') and public.is_cs_staff());
