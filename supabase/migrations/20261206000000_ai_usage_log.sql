-- Append-only log of billed Claude calls. Separate from business_reviews so that deleting a
-- draft does not lose its cost. No update or delete policies on purpose.
create table public.ai_usage (
  id uuid primary key default gen_random_uuid(),
  customer_id text not null,
  called_by text not null,
  model text not null,
  input_tokens integer not null,
  output_tokens integer not null,
  cost_usd numeric,
  created_at timestamptz not null default now()
);

alter table public.ai_usage enable row level security;

create policy "staff read ai_usage" on public.ai_usage
  for select to authenticated using (public.is_cs_staff());
create policy "staff insert ai_usage" on public.ai_usage
  for insert to authenticated with check (public.is_cs_staff());

-- Calls already stored with reviews.
insert into public.ai_usage (customer_id, called_by, model, input_tokens, output_tokens, cost_usd)
select r.customer_id, r.account_manager, c ->> 'model', (c ->> 'inputTokens')::int,
       (c ->> 'outputTokens')::int, (c ->> 'costUsd')::numeric
from public.business_reviews r, jsonb_array_elements(r.ai_calls) c;
