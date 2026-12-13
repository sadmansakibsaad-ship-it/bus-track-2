-- =====================================================================
--  BusTrack - 04_sample_data.sql   (demo data, all fictional)
--  Operators and bus names are invented. Coordinates are approximate.
--  Safe to run once on a fresh database. To run again, use 00_reset.sql
--  and then 01 - 04.
-- =====================================================================

-- ---------------------------------------------------------------------
--  A) Operators, buses, stops, routes
-- ---------------------------------------------------------------------
insert into operator (name) values
    ('Metro Ride Transport'), ('Capital Connect Ltd'),
    ('Blue Wave Transit'),    ('Dhaka Rapid Services');

insert into operator_contact (operator_id, contact_no)
select o.operator_id, v.contact_no
from (values
    ('Metro Ride Transport', '+880 1700-000101'),
    ('Metro Ride Transport', '+880 1700-000102'),
    ('Capital Connect Ltd',  '+880 1700-000201'),
    ('Blue Wave Transit',    '+880 1700-000301'),
    ('Dhaka Rapid Services', '+880 1700-000401'),
    ('Dhaka Rapid Services', '+880 1700-000402')
) v(op, contact_no)
join operator o on o.name = v.op;

insert into bus (bus_name, bus_type, status, operator_id)
select v.bus_name, v.bus_type, v.status, o.operator_id
from (values
    ('Metro Ride Express',      'AC',     'Active',      'Metro Ride Transport'),
    ('Metro Ride Classic',      'Non-AC', 'Active',      'Metro Ride Transport'),
    ('Capital Connect Premium', 'AC',     'Active',      'Capital Connect Ltd'),
    ('Capital Connect Standard','Non-AC', 'Active',      'Capital Connect Ltd'),
    ('Blue Wave Cruiser',       'AC',     'Active',      'Blue Wave Transit'),
    ('Blue Wave Local',         'Non-AC', 'Maintenance', 'Blue Wave Transit'),
    ('Dhaka Rapid Swift',       'AC',     'Active',      'Dhaka Rapid Services'),
    ('Dhaka Rapid Regular',     'Non-AC', 'Active',      'Dhaka Rapid Services')
) v(bus_name, bus_type, status, op)
join operator o on o.name = v.op;

insert into bus_stop (stop_name, area, latitude, longitude) values
    ('Mirpur 10',      'Mirpur',     23.806900, 90.368700),
    ('Mirpur 1',       'Mirpur',     23.795600, 90.353700),
    ('Technical',      'Mirpur',     23.783500, 90.346600),
    ('Gabtoli',        'Darussalam', 23.778600, 90.344500),
    ('Shyamoli',       'Shyamoli',   23.774700, 90.365400),
    ('Asad Gate',      'Mohammadpur',23.770000, 90.372000),
    ('Farmgate',       'Tejgaon',    23.756100, 90.387200),
    ('Shahbag',        'Ramna',      23.739000, 90.395800),
    ('Press Club',     'Paltan',     23.730500, 90.412000),
    ('Gulistan',       'Gulistan',   23.723100, 90.412500),
    ('Motijheel',      'Motijheel',  23.733000, 90.417200),
    ('Uttara Azampur', 'Uttara',     23.864700, 90.400300),
    ('Airport',        'Uttara',     23.851300, 90.408100),
    ('Khilkhet',       'Khilkhet',   23.828700, 90.423000),
    ('Mohakhali',      'Mohakhali',  23.778100, 90.403700),
    ('Banani',         'Banani',     23.793700, 90.406600),
    ('Gulshan 1',      'Gulshan',    23.780000, 90.416300),
    ('Badda',          'Badda',      23.780500, 90.426500),
    ('Rampura',        'Rampura',    23.761000, 90.425700),
    ('Malibagh',       'Malibagh',   23.749000, 90.412600);

insert into route (route_name, route_number) values
    ('Mirpur 10 - Motijheel',                'R-101'),
    ('Uttara - Gulistan',                    'R-202'),
    ('Mohakhali - Gabtoli',                  'R-303'),
    ('Banani - Motijheel (via Rampura)',     'R-404');

-- stops of each route in order
insert into route_stop (route_id, stop_id, stop_sequence)
select r.route_id, s.stop_id, v.seq
from (values
    ('R-101','Mirpur 10',1), ('R-101','Mirpur 1',2), ('R-101','Shyamoli',3),
    ('R-101','Farmgate',4),  ('R-101','Shahbag',5),  ('R-101','Press Club',6),
    ('R-101','Motijheel',7),

    ('R-202','Uttara Azampur',1), ('R-202','Airport',2), ('R-202','Khilkhet',3),
    ('R-202','Mohakhali',4), ('R-202','Farmgate',5), ('R-202','Shahbag',6),
    ('R-202','Gulistan',7),

    ('R-303','Mohakhali',1), ('R-303','Farmgate',2), ('R-303','Asad Gate',3),
    ('R-303','Shyamoli',4),  ('R-303','Technical',5), ('R-303','Gabtoli',6),

    ('R-404','Banani',1), ('R-404','Gulshan 1',2), ('R-404','Badda',3),
    ('R-404','Rampura',4), ('R-404','Malibagh',5), ('R-404','Motijheel',6)
) v(rn, sn, seq)
join route r    on r.route_number = v.rn
join bus_stop s on s.stop_name = v.sn;

-- which bus runs on which route
insert into service (service_type, first_departure, last_departure, bus_id, route_id)
select v.stype, v.first_dep::time, v.last_dep::time, b.bus_id, r.route_id
from (values
    ('Metro Ride Express',       'R-101', 'Express', '06:00', '22:00'),
    ('Metro Ride Classic',       'R-101', 'Regular', '05:30', '23:00'),
    ('Metro Ride Classic',       'R-303', 'Regular', '06:00', '21:30'),
    ('Capital Connect Premium',  'R-202', 'Express', '06:30', '22:30'),
    ('Capital Connect Standard', 'R-202', 'Regular', '05:45', '23:00'),
    ('Capital Connect Standard', 'R-303', 'Regular', '06:15', '21:45'),
    ('Blue Wave Cruiser',        'R-101', 'Express', '07:00', '21:00'),
    ('Blue Wave Cruiser',        'R-202', 'Regular', '07:00', '21:00'),
    ('Blue Wave Local',          'R-404', 'Regular', '06:00', '20:00'),
    ('Dhaka Rapid Swift',        'R-404', 'Express', '06:30', '22:00'),
    ('Dhaka Rapid Regular',      'R-404', 'Regular', '05:30', '22:30'),
    ('Dhaka Rapid Regular',      'R-303', 'Regular', '06:00', '22:00')
) v(bn, rn, stype, first_dep, last_dep)
join bus b   on b.bus_name = v.bn
join route r on r.route_number = v.rn;

-- fares for every forward stop pair of every service
--   10 taka base + 5 per stop travelled, AC buses cost 40% more
insert into fare (service_id, from_stop, to_stop, amount)
select s.service_id, a.stop_id, z.stop_id,
       round((10 + 5 * (z.stop_sequence - a.stop_sequence))
             * case when b.bus_type = 'AC' then 1.4 else 1.0 end)
from service s
join bus b        on b.bus_id = s.bus_id
join route_stop a on a.route_id = s.route_id
join route_stop z on z.route_id = s.route_id and z.stop_sequence > a.stop_sequence;

-- alternative routes
insert into alternative_route (preferred_route_id, alternative_route_id, reason, priority)
select p.route_id, a.route_id, v.reason, v.prio
from (values
    ('R-101', 'R-404', 'Also reaches Motijheel, via Rampura', 1),
    ('R-101', 'R-202', 'Shares Farmgate and Shahbag',         2),
    ('R-202', 'R-101', 'Shares Farmgate and Shahbag',         1),
    ('R-303', 'R-101', 'Connects Shyamoli to Farmgate',       1),
    ('R-404', 'R-101', 'Also reaches Motijheel, via Shahbag', 1)
) v(pr, ar, reason, prio)
join route p on p.route_number = v.pr
join route a on a.route_number = v.ar;


-- ---------------------------------------------------------------------
--  B) Demo accounts (they cannot log in: they have no password).
--     Inserting into auth.users fires the sign-up trigger, which creates
--     their app_user + passenger rows. If your Supabase project refuses this
--     insert, the notice below says so and the rest of the file still runs;
--     create real accounts on the website instead (guide, Troubleshooting).
-- ---------------------------------------------------------------------
do $$
begin
    insert into auth.users
        (id, instance_id, aud, role, email, email_confirmed_at,
         raw_user_meta_data, created_at, updated_at)
    select v.id::uuid, '00000000-0000-0000-0000-000000000000',
           'authenticated', 'authenticated', v.email, now(),
           jsonb_build_object('name', v.name), now(), now()
    from (values
        ('a0000000-0000-4000-8000-000000000001', 'rahim@demo.bustrack',        'Rahim Ahmed'),
        ('a0000000-0000-4000-8000-000000000002', 'nusrat@demo.bustrack',       'Nusrat Jahan'),
        ('a0000000-0000-4000-8000-000000000003', 'tanvir@demo.bustrack',       'Tanvir Hasan'),
        ('a0000000-0000-4000-8000-000000000004', 'sadia@demo.bustrack',        'Sadia Islam'),
        ('a0000000-0000-4000-8000-000000000005', 'imran@demo.bustrack',        'Imran Hossain'),
        ('a0000000-0000-4000-8000-000000000006', 'farhana@demo.bustrack',      'Farhana Akter'),
        ('a0000000-0000-4000-8000-000000000007', 'seed.admin@demo.bustrack',   'Demo Admin')
    ) v(id, email, name);

    perform make_admin('seed.admin@demo.bustrack');
exception when others then
    raise notice 'Demo accounts were skipped (%). Reviews/reports below will be skipped too.', sqlerrm;
end $$;


-- ---------------------------------------------------------------------
--  C) Reviews, reports, favourites (rows are skipped if the demo
--     accounts above do not exist)
-- ---------------------------------------------------------------------
insert into review (passenger_id, bus_id, cleanliness, comfort, punctuality, staff_behaviour, comment, created_at)
select u.user_id, b.bus_id, v.c, v.co, v.p, v.s, v.comment, now() - (v.days || ' days')::interval
from (values
    ('rahim@demo.bustrack',   'Metro Ride Express',       5,5,4,5, 'Clean seats and working AC. Driver was polite.', 3),
    ('nusrat@demo.bustrack',  'Metro Ride Express',       4,5,4,4, 'Comfortable, a little crowded at Farmgate.',     9),
    ('tanvir@demo.bustrack',  'Metro Ride Express',       5,4,5,5, 'Arrived exactly on time.',                       14),
    ('sadia@demo.bustrack',   'Metro Ride Classic',       3,3,3,4, 'Okay for the price. Seats are old.',             5),
    ('imran@demo.bustrack',   'Metro Ride Classic',       2,3,2,3, 'Waited 25 minutes at Mirpur 1.',                 12),
    ('rahim@demo.bustrack',   'Capital Connect Premium',  5,5,5,4, 'Best ride to Gulistan so far.',                  2),
    ('farhana@demo.bustrack', 'Capital Connect Premium',  4,4,4,5, 'Helpful conductor.',                             8),
    ('nusrat@demo.bustrack',  'Capital Connect Standard', 3,2,3,3, 'Very crowded in the evening.',                   6),
    ('tanvir@demo.bustrack',  'Capital Connect Standard', 2,2,3,2, 'Conductor was rude about change.',               11),
    ('sadia@demo.bustrack',   'Capital Connect Standard', 3,3,2,3, NULL,                                             20),
    ('imran@demo.bustrack',   'Blue Wave Cruiser',        4,4,3,4, 'Nice bus, sometimes late.',                      4),
    ('farhana@demo.bustrack', 'Blue Wave Cruiser',        5,4,4,4, 'Clean and quiet.',                               7),
    ('rahim@demo.bustrack',   'Blue Wave Cruiser',        4,5,4,5, NULL,                                             16),
    ('tanvir@demo.bustrack',  'Blue Wave Local',          2,2,2,3, 'Old bus, broke down once.',                      40),
    ('nusrat@demo.bustrack',  'Dhaka Rapid Swift',        5,5,5,5, 'Excellent in every way.',                        1),
    ('sadia@demo.bustrack',   'Dhaka Rapid Swift',        4,5,4,4, 'Smooth ride via Rampura.',                       10),
    ('imran@demo.bustrack',   'Dhaka Rapid Swift',        5,4,4,5, NULL,                                             13),
    ('farhana@demo.bustrack', 'Dhaka Rapid Regular',      3,3,3,3, 'Average.',                                       3),
    ('rahim@demo.bustrack',   'Dhaka Rapid Regular',      2,3,2,2, 'Overcharged me by 10 taka.',                     9),
    ('tanvir@demo.bustrack',  'Dhaka Rapid Regular',      3,2,3,3, 'Too many standing passengers.',                  15),
    ('nusrat@demo.bustrack',  'Dhaka Rapid Regular',      4,3,3,4, 'Better than last month.',                        2),
    ('sadia@demo.bustrack',   'Metro Ride Express',       4,4,4,4, 'Good value.',                                    18),
    ('farhana@demo.bustrack', 'Metro Ride Classic',       3,4,3,4, 'Friendly driver.',                               7),
    ('imran@demo.bustrack',   'Capital Connect Premium',  4,5,4,4, 'Comfortable seats.',                             21)
) v(email, bus, c, co, p, s, comment, days)
join app_user u on u.email = v.email
join passenger ps on ps.user_id = u.user_id
join bus b on b.bus_name = v.bus;

insert into passenger_report (passenger_id, bus_id, report_type, description, status, created_at, admin_id)
select u.user_id, b.bus_id, v.rtype, v.descr, v.status, now() - (v.days || ' days')::interval,
       case when v.status = 'Pending' then null
            else (select user_id from app_user where email = 'seed.admin@demo.bustrack') end
from (values
    ('tanvir@demo.bustrack',  'Capital Connect Standard', 'Rude behaviour',  'Conductor shouted at passengers.',           'Under review', 11),
    ('rahim@demo.bustrack',   'Dhaka Rapid Regular',      'Overcharging',    'Asked for 10 taka above the listed fare.',    'Resolved',     9),
    ('imran@demo.bustrack',   'Metro Ride Classic',       'Delay',           'Bus did not arrive for 25 minutes.',          'Pending',      12),
    ('nusrat@demo.bustrack',  'Capital Connect Standard', 'Overcrowding',    'Far above capacity during evening rush.',     'Pending',      6),
    ('sadia@demo.bustrack',   'Blue Wave Local',          'Safety',          'Brakes made a grinding noise.',               'Resolved',     41),
    ('farhana@demo.bustrack', 'Metro Ride Express',       'Cleanliness',     'Floor was dirty.',                            'Dismissed',    4)
) v(email, bus, rtype, descr, status, days)
join app_user u on u.email = v.email
join passenger ps on ps.user_id = u.user_id
join bus b on b.bus_name = v.bus;

insert into saves_bus (passenger_id, bus_id)
select u.user_id, b.bus_id
from (values
    ('rahim@demo.bustrack',  'Metro Ride Express'),
    ('rahim@demo.bustrack',  'Dhaka Rapid Swift'),
    ('nusrat@demo.bustrack', 'Dhaka Rapid Swift')
) v(email, bus)
join app_user u on u.email = v.email
join bus b on b.bus_name = v.bus;

insert into saves_route (passenger_id, route_id)
select u.user_id, r.route_id
from (values
    ('rahim@demo.bustrack',  'R-101'),
    ('nusrat@demo.bustrack', 'R-404')
) v(email, rn)
join app_user u on u.email = v.email
join route r on r.route_number = v.rn;


-- ---------------------------------------------------------------------
--  D) Live route updates (visible to the public only when Verified/Published)
-- ---------------------------------------------------------------------
insert into route_update (route_id, update_type, description, status, published_at, start_time, end_time, admin_id)
select r.route_id, v.utype, v.descr, v.status,
       case when v.status = 'Published' then now() - interval '30 minutes' end,
       now() + (v.start_h || ' hours')::interval,
       now() + (v.end_h   || ' hours')::interval,
       case when v.status in ('Verified', 'Published')
            then (select user_id from app_user where email = 'seed.admin@demo.bustrack') end
from (values
    ('R-101', 'Delay',     'Heavy traffic near Farmgate. Expect 15-20 minutes delay.', 'Published', -1, 3),
    ('R-202', 'Diversion', 'Buses avoid Shahbag due to a procession, using Kataban.',  'Published', -2, 4),
    ('R-303', 'Accident',  'Minor accident at Asad Gate, one lane blocked.',           'Verified',  -1, 2),
    ('R-404', 'Delay',     'Waterlogging near Rampura bridge. (awaiting verification)','Pending',    0, 5),
    ('R-101', 'Diversion', 'Possible closure at Press Club on Friday. (unconfirmed)',  'Pending',   24, 30)
) v(rn, utype, descr, status, start_h, end_h)
join route r on r.route_number = v.rn;
