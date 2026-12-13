-- =====================================================================
--  BusTrack - 00_reset.sql   (OPTIONAL: only to start over from zero)
--  Deletes every BusTrack table, view, function and the demo accounts.
--  Real accounts you created on the website are NOT deleted
--  (Authentication -> Users), but their BusTrack profile rows are.
-- =====================================================================

drop trigger if exists on_auth_user_created on auth.users;

drop view if exists review_feed;
drop view if exists bus_summary;

drop table if exists
    alternative_route, saves_route, saves_bus, route_update, passenger_report,
    review, fare, service, route_stop, bus_stop, route, bus,
    operator_contact, operator, admin, passenger, app_user
cascade;

drop function if exists search_buses(integer, integer);
drop function if exists make_admin(text);
drop function if exists is_admin();
drop function if exists handle_new_user();


delete from auth.users where email like '%@demo.bustrack';
