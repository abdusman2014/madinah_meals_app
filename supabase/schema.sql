-- Run this once in Supabase → SQL Editor

create table restaurants (
  id        text primary key,
  name      text    not null,
  phone     text    not null default '',
  address   text    not null default '',
  active    boolean not null default true,
  paid      float8  not null default 0
);

create table categories (
  id   text primary key,
  name text not null
);

create table dishes (
  id            text primary key,
  name          text    not null,
  category_id   text    not null references categories(id),
  restaurant_id text    not null references restaurants(id),
  price         float8  not null,
  cost          float8  not null,
  unit          text    not null default '',
  available     boolean not null default true
);

create table deals (
  id        text primary key,
  target    text   not null check (target in ('dish','category')),
  target_id text   not null,
  percent   float8 not null,
  active    boolean not null default true
);

create table customers (
  id    text primary key,
  name  text not null,
  phone text not null unique
);

create table riders (
  id    text primary key,
  name  text not null,
  phone text not null default ''
);

create table settings (
  id                 integer primary key default 1,
  loyalty_every      integer not null default 4,
  loyalty_percent    float8  not null default 20,
  loyalty_cap        float8  not null default 30,
  delivery_fee       float8  not null default 8,
  free_delivery_over float8  not null default 150,
  constraint one_row check (id = 1)
);

insert into settings default values;

create table orders (
  id               text   primary key,
  number           bigint generated always as identity,
  customer_id      text   not null references customers(id),
  customer_name    text   not null,
  customer_phone   text   not null,
  place_type       text   not null,
  place            text   not null,
  detail           text   not null default '',
  timing           text   not null,
  payment          text   not null,
  notes            text   not null default '',
  subtotal         float8 not null,
  deal_savings     float8 not null default 0,
  loyalty_discount float8 not null default 0,
  delivery_fee     float8 not null,
  status           text   not null default 'placed',
  rider_id         text   references riders(id),
  created_at       timestamptz not null default now()
);

create table order_lines (
  id            uuid   primary key default gen_random_uuid(),
  order_id      text   not null references orders(id) on delete cascade,
  dish_id       text   not null,
  dish_name     text   not null,
  restaurant_id text   not null,
  qty           float8 not null,
  base_price    float8 not null,
  unit_price    float8 not null,
  unit_cost     float8 not null,
  unit          text   not null default ''
);

-- Enable real-time for the orders table
alter publication supabase_realtime add table orders;

-- Row Level Security — allow all for now (tighten before going public)
alter table restaurants  enable row level security;
alter table categories   enable row level security;
alter table dishes       enable row level security;
alter table deals        enable row level security;
alter table customers    enable row level security;
alter table riders       enable row level security;
alter table settings     enable row level security;
alter table orders       enable row level security;
alter table order_lines  enable row level security;

create policy "public" on restaurants  for all using (true) with check (true);
create policy "public" on categories   for all using (true) with check (true);
create policy "public" on dishes       for all using (true) with check (true);
create policy "public" on deals        for all using (true) with check (true);
create policy "public" on customers    for all using (true) with check (true);
create policy "public" on riders       for all using (true) with check (true);
create policy "public" on settings     for all using (true) with check (true);
create policy "public" on orders       for all using (true) with check (true);
create policy "public" on order_lines  for all using (true) with check (true);
