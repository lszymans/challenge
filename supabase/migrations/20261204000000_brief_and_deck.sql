-- An approved review now has two files: the internal brief and the editable customer deck.
-- `pdf_path` stays for reviews approved before the split.
alter table public.business_reviews
  add column brief_path text,
  add column deck_path text;
