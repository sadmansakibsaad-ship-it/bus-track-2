-- =====================================================================
--  BusTrack - 02_security.sql
--  1) Automatic profile creation when someone signs up
--  2) Admin helper functions
--  3) Row Level Security (who may read / write what)
--
--  Why this file matters: the website talks to the database directly from
--  the visitor's browser, so the database itself must refuse anything a
--  visitor should not do. RLS policies are those rules.
-- =====================================================================


-- ---------------------------------------------------------------------
--  1) Sign-up trigger: auth.users row  ->  app_user + passenger rows
--     (every new account starts as a Passenger)
-- ---------------------------------------------------------------------
create or replace function handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
    insert into app_user (user_id, name, email, phone)
    values (
        new.id,
        coalesce(nullif(trim(new.raw_user_meta_data ->> 'name'), ''),
                 split_part(new.email, '@', 1)),
        new.email,
        nullif(trim(new.raw_user_meta_data ->> 'phone'), '')
    );
    insert into passenger (user_id) values (new.id);
    return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
    after insert on auth.users
    for each row execute function handle_new_user();

-- accounts that already existed before this trigger was created
insert into app_user (user_id, name, email)
select u.id, split_part(u.email, '@', 1), u.email
from auth.users u
where u.email is not null
  and not exists (select 1 from app_user a where a.user_id = u.id);

insert into passenger (user_id)
select a.user_id from app_user a
where not exists (select 1 from admin d     where d.user_id = a.user_id)
  and not exists (select 1 from passenger p where p.user_id = a.user_id);


-- ---------------------------------------------------------------------
--  2) Helper functions
-- ---------------------------------------------------------------------

-- true when the logged-in user is an admin. SECURITY DEFINER so that it can
-- look inside the admin table without being blocked by that table's own RLS.
create or replace function is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select exists (select 1 from admin where user_id = auth.uid());
$$;

grant execute on function is_admin() to anon, authenticated;

-- Promote an account to admin. Run ONLY from the SQL Editor:
--     select make_admin('your.email@example.com');
-- Disjoint specialization: the person stops being a Passenger.
create or replace function make_admin(p_email text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
    v_id uuid;
begin
    select user_id into v_id from app_user where lower(email) = lower(p_email);
    if v_id is null then
        raise exception 'No account with email % - sign up on the website first.', p_email;
    end if;

    delete from passenger where user_id = v_id;
    insert into admin (user_id) values (v_id) on conflict do nothing;
    return p_email || ' is now an admin';
end;
$$;

revoke all on function make_admin(text) from public, anon, authenticated;


-- ---------------------------------------------------------------------
--  3) Table privileges: visitors (anon) can never write anything.
--     RLS below is the second lock on the same door.
-- ---------------------------------------------------------------------
revoke insert, update, delete, truncate on all tables in schema public from anon;
revoke truncate on all tables in schema public from authenticated;

-- logged-in users may change only name and phone of their own profile
revoke update on app_user from authenticated;
grant  update (name, phone) on app_user to authenticated;


-- ---------------------------------------------------------------------
--  4) Row Level Security
-- ---------------------------------------------------------------------
alter table app_user          enable row level security;
alter table passenger         enable row level security;
alter table admin             enable row level security;
alter table operator          enable row level security;
alter table operator_contact  enable row level security;
alter table bus               enable row level security;
alter table route             enable row level security;
alter table bus_stop          enable row level security;
alter table route_stop        enable row level security;
alter table service           enable row level security;
alter table fare              enable row level security;
alter table review            enable row level security;
alter table passenger_report  enable row level security;
alter table route_update      enable row level security;
alter table saves_bus         enable row level security;
alter table saves_route       enable row level security;
alter table alternative_route enable row level security;

-- 4a) Master data: everyone can read, only admins can change ----------
do $$
declare
    t text;
begin
    foreach t in array array['operator','operator_contact','bus','route','bus_stop',
                             'route_stop','service','fare','alternative_route']
    loop
        execute format('drop policy if exists "public read" on %I', t);
        execute format('drop policy if exists "admin write" on %I', t);
        execute format('create policy "public read" on %I for select to anon, authenticated using (true)', t);
        execute format('create policy "admin write" on %I for all to authenticated using (is_admin()) with check (is_admin())', t);
    end loop;
end $$;

-- 4b) Users ------------------------------------------------------------
drop policy if exists "own or admin read" on app_user;
create policy "own or admin read" on app_user
    for select to authenticated
    using (user_id = auth.uid() or is_admin());

drop policy if exists "own update" on app_user;
create policy "own update" on app_user
    for update to authenticated
    using (user_id = auth.uid())
    with check (user_id = auth.uid());

drop policy if exists "own or admin read" on passenger;
create policy "own or admin read" on passenger
    for select to authenticated
    using (user_id = auth.uid() or is_admin());

drop policy if exists "own or admin read" on admin;
create policy "own or admin read" on admin
    for select to authenticated
    using (user_id = auth.uid() or is_admin());
-- (no insert/update/delete policy on passenger/admin: only make_admin() can change roles)

-- 4c) Reviews: everyone reads; passengers write their own -------------
drop policy if exists "public read" on review;
create policy "public read" on review
    for select to anon, authenticated using (true);

drop policy if exists "passenger insert own" on review;
create policy "passenger insert own" on review
    for insert to authenticated
    with check (passenger_id = auth.uid());

drop policy if exists "own update" on review;
create policy "own update" on review
    for update to authenticated
    using (passenger_id = auth.uid())
    with check (passenger_id = auth.uid());

drop policy if exists "own or admin delete" on review;
create policy "own or admin delete" on review
    for delete to authenticated
    using (passenger_id = auth.uid() or is_admin());

-- 4d) Reports: private to the author and the admins -------------------
drop policy if exists "own or admin read" on passenger_report;
create policy "own or admin read" on passenger_report
    for select to authenticated
    using (passenger_id = auth.uid() or is_admin());

drop policy if exists "passenger insert own" on passenger_report;
create policy "passenger insert own" on passenger_report
    for insert to authenticated
    with check (passenger_id = auth.uid() and status = 'Pending' and admin_id is null);

drop policy if exists "admin update" on passenger_report;
create policy "admin update" on passenger_report
    for update to authenticated
    using (is_admin()) with check (is_admin());

drop policy if exists "admin delete" on passenger_report;
create policy "admin delete" on passenger_report
    for delete to authenticated using (is_admin());

-- 4e) Live route updates: public sees only verified/published ones ----
drop policy if exists "public sees verified" on route_update;
create policy "public sees verified" on route_update
    for select to anon, authenticated
    using (status in ('Verified', 'Published'));

drop policy if exists "admin all" on route_update;
create policy "admin all" on route_update
    for all to authenticated
    using (is_admin()) with check (is_admin());

-- 4f) Favourites: each passenger manages only their own ---------------
do $$
declare
    t text;
begin
    foreach t in array array['saves_bus','saves_route']
    loop
        execute format('drop policy if exists "own read"   on %I', t);
        execute format('drop policy if exists "own insert" on %I', t);
        execute format('drop policy if exists "own delete" on %I', t);
        execute format('create policy "own read"   on %I for select to authenticated using (passenger_id = auth.uid())', t);
        execute format('create policy "own insert" on %I for insert to authenticated with check (passenger_id = auth.uid())', t);
        execute format('create policy "own delete" on %I for delete to authenticated using (passenger_id = auth.uid())', t);
    end loop;
end $$;
