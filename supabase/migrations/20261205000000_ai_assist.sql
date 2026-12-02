-- Every Claude suggestion requested for a review, with its token usage and cost.
alter table public.business_reviews
  add column ai_calls jsonb not null default '[]'::jsonb;
