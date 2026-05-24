-- PageSpeed Insights metrics on audits
alter table public.audits
  add column if not exists fcp text,
  add column if not exists lcp text,
  add column if not exists tbt text,
  add column if not exists speed_index text;

create index if not exists audits_client_id_idx on public.audits (client_id);
