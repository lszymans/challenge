-- CS-4 Business review preparation: weekly data exports and business reviews.
--
-- WARNING: the app has no login yet, so the policies below grant the `anon` role read/write
-- access. That is acceptable only for local/dev use with the fictional data room. Before any
-- real deployment, add Supabase Auth and replace these policies with per-user ones.

create table public.data_exports (
  id uuid primary key default gen_random_uuid(),
  export_date date not null,
  uploaded_by text not null,
  uploaded_at timestamptz not null default now(),
  -- Per source: file name, row count, latest date found, warnings.
  sources jsonb not null default '{}'::jsonb,
  status text not null check (status in ('complete', 'partial'))
);

create index data_exports_uploaded_at_idx on public.data_exports (uploaded_at desc);

create table public.business_reviews (
  id uuid primary key default gen_random_uuid(),
  customer_id text not null,
  customer_name text not null,
  account_manager text not null,
  export_id uuid not null references public.data_exports (id),
  status text not null default 'draft' check (status in ('draft', 'approved')),
  pack jsonb not null,
  decisions jsonb not null default '{}'::jsonb,
  am_notes text not null default '',
  opened_at timestamptz not null default now(),
  approved_at timestamptz,
  approved_by text,
  pdf_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index business_reviews_customer_idx
  on public.business_reviews (customer_id, created_at desc);
create index business_reviews_am_idx
  on public.business_reviews (account_manager, created_at desc);

create function public.touch_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger business_reviews_touch
  before update on public.business_reviews
  for each row execute function public.touch_updated_at();

alter table public.data_exports enable row level security;
alter table public.business_reviews enable row level security;

-- Dev-only open access (see warning at the top).
create policy "dev anon all data_exports" on public.data_exports
  for all to anon, authenticated using (true) with check (true);
create policy "dev anon all business_reviews" on public.business_reviews
  for all to anon, authenticated using (true) with check (true);

-- Storage: raw CSV snapshots per export, and approved review PDFs.
insert into storage.buckets (id, name, public)
values ('exports', 'exports', false), ('review-reports', 'review-reports', false)
on conflict (id) do nothing;

create policy "dev anon read cs4 buckets" on storage.objects
  for select to anon, authenticated
  using (bucket_id in ('exports', 'review-reports'));
create policy "dev anon insert cs4 buckets" on storage.objects
  for insert to anon, authenticated
  with check (bucket_id in ('exports', 'review-reports'));
create policy "dev anon update cs4 buckets" on storage.objects
  for update to anon, authenticated
  using (bucket_id in ('exports', 'review-reports'));
