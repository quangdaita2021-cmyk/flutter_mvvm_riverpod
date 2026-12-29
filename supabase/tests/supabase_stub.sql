-- The parts of a Supabase project that the migration relies on, so that it can
-- be tested on a plain PostgreSQL.
create role anon nologin;
create role authenticated nologin;
create schema auth;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable as
  $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
grant usage on schema auth, public to anon, authenticated;
grant execute on function auth.uid() to anon, authenticated;
alter default privileges in schema public
  grant all on tables to anon, authenticated;
create publication supabase_realtime;
