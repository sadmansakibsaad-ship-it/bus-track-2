-- =====================================================================
--  BusTrack - 03_views_and_search.sql
--  Derived attributes (never stored): Overall_rating, Reliability_score
--  + the bus search used by the home page.
-- =====================================================================

-- One row per bus with its ratings and reliability score.
--   avg_rating        = average of the four sub-ratings over all reviews
--   report_count      = passenger reports that were not dismissed
--   reliability_score = avg_rating * 20  (0-100)  minus 2 points per report
-- (the view runs with its owner's rights so anyone can see these totals
--  without being able to read the underlying reports)
drop view if exists bus_summary cascade;
create view bus_summary as
select
    b.bus_id,
    b.bus_name,
    b.bus_type,
    b.status,
    b.operator_id,
    o.name                                   as operator_name,
    coalesce(r.review_count, 0)              as review_count,
    r.avg_cleanliness,
    r.avg_comfort,
    r.avg_punctuality,
    r.avg_staff_behaviour,
    r.avg_rating,
    coalesce(p.report_count, 0)              as report_count,
    case when r.review_count is null then null
         else greatest(0, round(r.avg_rating * 20 - 2 * coalesce(p.report_count, 0), 1))
    end                                      as reliability_score
from bus b
join operator o on o.operator_id = b.operator_id
left join (
    select bus_id,
           count(*)                                   as review_count,
           round(avg(cleanliness), 2)                 as avg_cleanliness,
           round(avg(comfort), 2)                     as avg_comfort,
           round(avg(punctuality), 2)                 as avg_punctuality,
           round(avg(staff_behaviour), 2)             as avg_staff_behaviour,
           round(avg((cleanliness + comfort + punctuality + staff_behaviour) / 4.0), 2) as avg_rating
    from review
    group by bus_id
) r on r.bus_id = b.bus_id
left join (
    select bus_id, count(*) as report_count
    from passenger_report
    where status <> 'Dismissed'
    group by bus_id
) p on p.bus_id = b.bus_id;

-- Reviews with the reviewer's name and the derived overall rating.
drop view if exists review_feed;
create view review_feed as
select
    rv.review_id,
    rv.bus_id,
    rv.passenger_id,
    u.name                                                                  as reviewer_name,
    rv.cleanliness, rv.comfort, rv.punctuality, rv.staff_behaviour,
    round((rv.cleanliness + rv.comfort + rv.punctuality + rv.staff_behaviour) / 4.0, 2) as overall_rating,
    rv.comment,
    rv.created_at
from review rv
join app_user u on u.user_id = rv.passenger_id;

-- Search: which active buses go from stop A to stop B (A before B on the route)?
create or replace function search_buses(p_from integer, p_to integer)
returns table (
    bus_id            integer,
    bus_name          text,
    bus_type          text,
    operator_name     text,
    service_id        integer,
    service_type      text,
    route_id          integer,
    route_number      text,
    route_name        text,
    first_departure   time,
    last_departure    time,
    fare              numeric,
    avg_rating        numeric,
    review_count      bigint,
    report_count      bigint,
    reliability_score numeric
)
language sql
stable
as $$
    select  b.bus_id,
            b.bus_name::text,
            b.bus_type::text,
            o.name::text,
            s.service_id,
            s.service_type::text,
            r.route_id,
            r.route_number::text,
            r.route_name::text,
            s.first_departure,
            s.last_departure,
            f.amount,
            bs.avg_rating,
            bs.review_count,
            bs.report_count,
            bs.reliability_score
    from route_stop a
    join route_stop z   on z.route_id = a.route_id and z.stop_sequence > a.stop_sequence
    join route r        on r.route_id = a.route_id and r.is_active
    join service s      on s.route_id = r.route_id
    join bus b          on b.bus_id = s.bus_id and b.status = 'Active'
    join operator o     on o.operator_id = b.operator_id
    left join fare f    on f.service_id = s.service_id
                       and f.from_stop = a.stop_id and f.to_stop = z.stop_id
    left join bus_summary bs on bs.bus_id = b.bus_id
    where a.stop_id = p_from
      and z.stop_id = p_to
    order by f.amount nulls last, bs.reliability_score desc nulls last, b.bus_name;
$$;

grant select on bus_summary, review_feed to anon, authenticated;
grant execute on function search_buses(integer, integer) to anon, authenticated;
