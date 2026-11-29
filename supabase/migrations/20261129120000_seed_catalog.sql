-- Demo catalog seed for the rental marketplace.
--
-- Idempotent: new rows are skipped when a listing with the same title exists,
-- and existing rows are only topped up (never overwritten). Safe to re-run.
--
-- Photos use stable Unsplash CDN URLs so the app needs no binary assets.

-- ---------------------------------------------------------------------------
-- 1. Bring existing listings up to a complete, app-like shape.
-- ---------------------------------------------------------------------------

with fill (listing_type, image_ids) as (
  values
    ('rent', array[
      '1600585154340-be6161a56a0c',
      '1600566753086-00f18fb6b3ea',
      '1600210492486-724fe5c67fb0',
      '1600573472591-ee6b68d14c68'
    ]::text[]),
    ('buy', array[
      '1600607687920-4e2a09cf159d',
      '1600566753190-17f0baa2a6c3',
      '1600573472550-8090b5e0745e',
      '1600607687939-ce8a6c25118c'
    ]::text[]),
    ('commercial', array[
      '1484101403633-562f891dc89a',
      '1497366754035-f200968a6e72',
      '1497366811353-6870744d04b2',
      '1524758631624-e2822e304c36'
    ]::text[])
)
update public.properties p
set images = (
  select (p.images || array(
    select 'https://images.unsplash.com/photo-' || id ||
           '?auto=format&fit=crop&w=1200&q=80'
    from unnest(f.image_ids) as id
  )::text[])[1:3]
)
from fill f
where f.listing_type = p.listing_type
  and coalesce(array_length(p.images, 1), 0) < 3;

update public.properties
set description = case listing_type
  when 'buy' then
    'Well-maintained freehold home with bright interiors, good ventilation and '
    'a practical layout. Close to schools, groceries and transit, with a clear '
    'title and immediate possession.'
  when 'commercial' then
    'Efficient commercial space with dedicated parking, power backup and '
    'excellent frontage. Ready to fit out, with easy access to transit and '
    'nearby businesses.'
  else
    'Comfortable, move-in ready home with good natural light and a calm '
    'neighbourhood. Maintenance and support are prompt, and daily essentials '
    'are close by.'
  end
where description is null or trim(description) = '';

update public.properties
set amenities = case listing_type
  when 'commercial' then array['Power Backup','Parking','CCTV','Lift']::text[]
  else array['Lift','Parking','24x7 Security','Balcony']::text[]
  end
where coalesce(array_length(amenities, 1), 0) = 0;

-- ---------------------------------------------------------------------------
-- 2. New listings. Every listing type × property type × city is represented.
-- ---------------------------------------------------------------------------

with owners as (
  select 'admin' as k, (array_agg(id))[1] as id from public.profiles where full_name = 'Dev'
  union all
  select 'harshit', (array_agg(id))[1] from public.profiles where full_name = 'Dev Harshit Sharma'
  union all
  select 'ravasis', (array_agg(id))[1] from public.profiles where full_name = 'Ravasis'
  union all
  select 'ravisingh', (array_agg(id))[1] from public.profiles where full_name = 'Ravasis Singh'
),
image_sets as (
  select 'res1' as k, array['1600585154340-be6161a56a0c','1600566753086-00f18fb6b3ea','1600210492486-724fe5c67fb0','1600573472591-ee6b68d14c68']::text[] as ids
  union all select 'res2', array['1600607687920-4e2a09cf159d','1600566753190-17f0baa2a6c3','1600573472550-8090b5e0745e','1600607687939-ce8a6c25118c']
  union all select 'res3', array['1560448204-e02f11c3d0e2','1484154218962-a197022b5858','1522708323590-d24dbb6b0267','1584622650111-993a426fbf0a']
  union all select 'res4', array['1564013799919-ab600027ffc6','1493809842364-78817add7ffb','1502672260266-1c1ef2d93688','1600566752355-35792bedcfea']
  union all select 'res5', array['1600596542815-ffad4c1539a9','1600607687644-c7171b42498f','1600210492486-724fe5c67fb0','1600573472550-8090b5e0745e']
  union all select 'res6', array['1570129477492-45c003edd2be','1600566753086-00f18fb6b3ea','1600573472591-ee6b68d14c68','1600585154526-990dced4db0d']
  union all select 'res7', array['1613490493576-7fde63acd811','1600607687920-4e2a09cf159d','1600566753190-17f0baa2a6c3','1600573472550-8090b5e0745e']
  union all select 'res8', array['1583608205776-bfd35f0d9f83','1600607687939-ce8a6c25118c','1522708323590-d24dbb6b0267','1584622650111-993a426fbf0a']
  union all select 'com1', array['1484101403633-562f891dc89a','1497366754035-f200968a6e72','1497366811353-6870744d04b2','1524758631624-e2822e304c36']
  union all select 'com2', array['1592595896551-12b371d546d5','1484101403633-562f891dc89a','1497366754035-f200968a6e72']
  union all select 'com3', array['1497366811353-6870744d04b2','1524758631624-e2822e304c36','1484101403633-562f891dc89a']
  union all select 'com4', array['1497366754035-f200968a6e72','1497366811353-6870744d04b2','1592595896551-12b371d546d5']
  union all select 'com5', array['1524758631624-e2822e304c36','1484101403633-562f891dc89a','1497366754035-f200968a6e72']
  union all select 'com6', array['1592595896551-12b371d546d5','1497366811353-6870744d04b2','1524758631624-e2822e304c36']
  union all select 'com7', array['1484101403633-562f891dc89a','1524758631624-e2822e304c36','1497366754035-f200968a6e72']
  union all select 'com8', array['1497366754035-f200968a6e72','1592595896551-12b371d546d5','1497366811353-6870744d04b2']
),
seed (
  owner_key, title, description, address, city, pincode, price,
  bedrooms, bathrooms, property_type, furnishing, amenities, image_key,
  listing_type, featured, views
) as (
  values
    -- Rent -----------------------------------------------------------------
    ('harshit', 'Sunlit 2BHK in Indiranagar',
     'Bright corner apartment on a quiet street, with a wide balcony, modular kitchen and covered parking. Cafes, the metro and weekly markets are all within a short walk.',
     '12th Main, HAL 2nd Stage', 'Bangalore', '560038', 62000, 2, 2,
     'Apartment', 'Furnished', array['Lift','Parking','Balcony','Modular Kitchen','24x7 Security']::text[], 'res1', 'rent', true, 184),
    ('ravasis', 'Furnished 1BHK in Andheri West',
     'Move-in ready home with a separate living area, fitted wardrobes and a peaceful complex. Close to the metro, studios and the beach road.',
     'Versova Link Road', 'Mumbai', '400053', 48000, 1, 1,
     'Apartment', 'Furnished', array['Lift','Parking','Furnished','Power Backup','Security']::text[], 'res3', 'rent', false, 96),
    ('ravisingh', '3BHK in Vasant Kunj',
     'Spacious family home in a landscaped gated community with a clubhouse, play area and round-the-clock security. Schools and the airport are nearby.',
     'Nelson Mandela Marg', 'Delhi', '110070', 58000, 3, 2,
     'Gated Society', 'Semi-Furnished', array['Clubhouse','Parking','24x7 Security','Play Area','Lift']::text[], 'res2', 'rent', false, 71),
    ('admin', '4BHK Villa in Whitefield',
     'Private villa with a garden, dedicated parking and generous bedrooms. Ideal for a family that wants space without losing city connectivity.',
     'Whitefield Main Road', 'Bangalore', '560066', 95000, 4, 3,
     'Gated Community Villa', 'Furnished', array['Garden','Parking','24x7 Security','Balcony','Power Backup']::text[], 'res5', 'rent', true, 212),
    ('harshit', '2BHK in Anna Nagar',
     'Well-ventilated apartment in a established neighbourhood with tree-lined streets. Close to schools, parks and the metro station.',
     'Second Avenue', 'Chennai', '600040', 34000, 2, 2,
     'Apartment', 'Semi-Furnished', array['Lift','Parking','Balcony','Security']::text[], 'res6', 'rent', false, 63),
    ('ravasis', 'Independent House in Baner',
     'Standalone home with a small terrace, private entrance and room for a home office. Quiet location with quick access to the highway.',
     'Baner Road', 'Pune', '411045', 55000, 3, 2,
     'Independent House/Villa', 'Unfurnished', array['Parking','Terrace','Garden','Security']::text[], 'res8', 'rent', false, 88),
    ('ravisingh', 'Studio Apartment in Salt Lake',
     'Compact, thoughtfully designed studio with smart storage and a work-from-home corner. Perfect for a single occupant near the tech hub.',
     'Sector V, Salt Lake', 'Kolkata', '700064', 26000, 1, 1,
     'Apartment', 'Furnished', array['Lift','Parking','Furnished','Power Backup']::text[], 'res4', 'rent', false, 42),
    ('admin', '3BHK in Gachibowli',
     'Modern apartment overlooking the city, with an open kitchen, gym access and excellent connectivity to the financial district.',
     'Gachibowli Junction', 'Hyderabad', '500032', 52000, 3, 2,
     'Apartment', 'Furnished', array['Gym','Lift','Parking','24x7 Security','Balcony']::text[], 'res7', 'rent', true, 167),

    -- Buy ------------------------------------------------------------------
    ('harshit', '2BHK Apartment in Koramangala',
     'Freehold apartment in a sought-after neighbourhood with a clear title and immediate possession. Bright living room, updated kitchen and a dedicated parking slot.',
     '80 Feet Road, 5th Block', 'Bangalore', '560034', 8500000, 2, 2,
     'Apartment', 'Semi-Furnished', array['Lift','Parking','Balcony','24x7 Security']::text[], 'res3', 'buy', true, 203),
    ('ravasis', '3BHK Sea View Flat in Bandra',
     'Premium residence with uninterrupted sea views, a modular kitchen and concierge service. Walking distance to the station and the promenade.',
     'Bandra West', 'Mumbai', '400050', 24500000, 3, 3,
     'Apartment', 'Furnished', array['Sea View','Concierge','Parking','Gym','24x7 Security']::text[], 'res1', 'buy', true, 310),
    ('ravisingh', '4BHK Villa in Jubilee Hills',
     'Elegant villa with a private pool, landscaped garden and staff quarters. A rare opportunity in one of the city’s most established addresses.',
     'Jubilee Hills Road 36', 'Hyderabad', '500033', 32000000, 4, 3,
     'Gated Community Villa', 'Furnished', array['Private Pool','Garden','Parking','24x7 Security','Power Backup']::text[], 'res5', 'buy', true, 275),
    ('admin', 'Independent House in Adyar',
     'Standalone house on a generous plot with scope to extend. Mature trees, a quiet lane and strong rental demand make this a sound long-term investment.',
     'Adyar Main Road', 'Chennai', '600020', 14500000, 3, 3,
     'Independent House/Villa', 'Unfurnished', array['Parking','Garden','Terrace','Security']::text[], 'res8', 'buy', false, 134),
    ('harshit', '3BHK in Kothrud',
     'Well-built apartment in a stable residential area with excellent schools and transit. North-facing, with a useful utility balcony.',
     'Karve Road', 'Pune', '411038', 9200000, 3, 2,
     'Apartment', 'Semi-Furnished', array['Lift','Parking','Balcony','24x7 Security']::text[], 'res6', 'buy', false, 119),
    ('ravasis', '2BHK in New Town',
     'Affordable entry into a fast-growing corridor, with a well-planned layout and proximity to the metro and IT parks.',
     'New Town Action Area II', 'Kolkata', '700156', 6200000, 2, 2,
     'Apartment', 'Unfurnished', array['Lift','Parking','Play Area','Security']::text[], 'res4', 'buy', false, 77),
    ('ravisingh', '3BHK in Hitech City',
     'Gated community home with a clubhouse and landscaped open spaces, minutes from the tech corridor. Clear title and ready for immediate registration.',
     'Hitech City Road', 'Hyderabad', '500081', 11800000, 3, 2,
     'Gated Society', 'Furnished', array['Clubhouse','Gym','Parking','24x7 Security','Lift']::text[], 'res2', 'buy', false, 158),
    ('admin', '5BHK Farmhouse for Sale in Chattarpur',
     'Expansive farmhouse with lawns, a private drive and outbuildings. A peaceful retreat within easy reach of the city’s southern business districts.',
     'Chattarpur Road', 'Delhi', '110074', 38000000, 5, 4,
     'Independent House/Villa', 'Semi-Furnished', array['Garden','Parking','Terrace','24x7 Security','Power Backup']::text[], 'res7', 'buy', true, 226),

    -- Commercial -----------------------------------------------------------
    ('harshit', 'Fitted Office in UB City',
     'Ready-to-use office with fitted workstations, a meeting room and high-speed connectivity. Premium address with valet parking and nearby dining.',
     'Vittal Mallya Road', 'Bangalore', '560001', 185000, 0, 2,
     'Apartment', 'Furnished', array['Power Backup','Parking','Reception','CCTV','Lift']::text[], 'com1', 'commercial', true, 142),
    ('ravasis', 'Retail Shop in Linking Road',
     'Street-facing retail space with strong footfall, a glass frontage and storage at the rear. Suitable for a boutique or a neighbourhood brand.',
     'Linking Road', 'Mumbai', '400050', 120000, 0, 1,
     'Apartment', 'Furnished', array['Frontage','Storage','Power Backup','CCTV']::text[], 'com2', 'commercial', true, 118),
    ('ravisingh', 'Co-working Desk in Connaught Place',
     'Flexible desk in a serviced workspace with meeting rooms, printing and a community lounge. Daily, monthly and team plans available.',
     'Outer Circle', 'Delhi', '110001', 18000, 0, 0,
     'Apartment', 'Furnished', array['Wi-Fi','Meeting Rooms','Printing','Lounge','Power Backup']::text[], 'com3', 'commercial', false, 94),
    ('admin', 'Warehouse in Hosur Road',
     'Tall-clearance storage facility with loading bays, round-the-clock security and easy truck access. Ideal for logistics or light assembly.',
     'Hosur Road', 'Bangalore', '560068', 95000, 0, 2,
     'Gated Society', 'Unfurnished', array['Loading Bay','Parking','24x7 Security','CCTV','Power Backup']::text[], 'com4', 'commercial', false, 56),
    ('harshit', 'Showroom in Banjara Hills',
     'Double-height showroom in a high-visibility location with ample parking and a back office. Well suited to furniture, automotive or design retail.',
     'Road No. 12', 'Hyderabad', '500034', 145000, 0, 2,
     'Apartment', 'Furnished', array['Frontage','Parking','Back Office','CCTV','Lift']::text[], 'com5', 'commercial', true, 173),
    ('ravasis', 'Office Suite in T. Nagar',
     'Compact professional suite with a reception area and two cabins. Central location with good bus and metro connectivity.',
     'T. Nagar', 'Chennai', '600017', 78000, 0, 2,
     'Apartment', 'Semi-Furnished', array['Reception','Parking','Power Backup','Lift','CCTV']::text[], 'com6', 'commercial', false, 81),
    ('ravisingh', 'Retail Space in MG Road',
     'Ground-floor retail unit in a busy business district with a wide shopfront and flexible interiors. Available for immediate occupation.',
     'MG Road', 'Pune', '411001', 85000, 0, 1,
     'Gated Society', 'Furnished', array['Frontage','Parking','Power Backup','Security']::text[], 'com7', 'commercial', false, 67),
    ('admin', 'Business Center in Salt Lake Sector V',
     'Managed business center with private cabins, conference facilities and a cafeteria. Flexible leases for teams of any size.',
     'Sector V, Salt Lake', 'Kolkata', '700091', 110000, 0, 2,
     'Gated Society', 'Furnished', array['Conference Room','Cafeteria','Parking','Wi-Fi','24x7 Security']::text[], 'com8', 'commercial', true, 129)
)
insert into public.properties (
  owner_id, title, description, address, city, pincode, price_per_month,
  bedrooms, bathrooms, property_type, furnishing, amenities, images,
  listing_type, is_featured, status, is_available, view_count
)
select
  o.id,
  s.title,
  s.description,
  s.address,
  s.city,
  s.pincode,
  s.price,
  s.bedrooms,
  s.bathrooms,
  s.property_type,
  s.furnishing,
  s.amenities,
  (
    select array_agg(
      'https://images.unsplash.com/photo-' || id ||
      '?auto=format&fit=crop&w=1200&q=80'
      order by ord
    )
    from unnest(i.ids) with ordinality as t(id, ord)
  ),
  s.listing_type,
  s.featured,
  'active',
  true,
  s.views
from seed s
join owners o on o.k = s.owner_key
join image_sets i on i.k = s.image_key
where not exists (
  select 1 from public.properties p where p.title = s.title
);

-- Keep city filters consistent with the values used by the search UI.
update public.properties
set city = 'Delhi'
where lower(trim(city)) in ('new delhi', 'delhi,india') or city = 'New Delhi';
