-- NOXA FOLLOWERS IND — additive foundation v1
-- Untuk project Supabase BARU khusus NOXA. Semua tabel memakai prefix noxa_.
-- Jalankan sekali di SQL Editor project Supabase BARU khusus NOXA. Tidak mengubah project F2M1.
begin;

create extension if not exists pgcrypto;

create table if not exists public.noxa_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text,
  avatar_url text,
  role text not null default 'user' check (role in ('user','subscriber','reseller','vip','admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.noxa_products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text unique not null,
  description text not null default '',
  category text not null,
  image_url text,
  price numeric(14,2) not null default 0 check (price >= 0),
  unit_label text not null default 'unit',
  min_quantity integer not null default 1 check (min_quantity > 0),
  max_quantity integer,
  requires_roblox_username boolean not null default false,
  requires_target_link boolean not null default false,
  requirements jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  sort_order integer not null default 100,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.noxa_vouchers (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,
  discount_type text not null check (discount_type in ('percent','fixed')),
  discount_value numeric(14,2) not null check (discount_value > 0),
  max_discount numeric(14,2),
  min_order numeric(14,2) not null default 0,
  usage_limit integer,
  per_user_limit integer not null default 1,
  used_count integer not null default 0,
  starts_at timestamptz,
  expires_at timestamptz,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_orders (
  id uuid primary key default gen_random_uuid(),
  order_no bigint generated always as identity unique,
  user_id uuid not null references auth.users(id),
  product_id uuid references public.noxa_products(id) on delete set null,
  product_name text not null,
  product_category text not null,
  quantity integer not null check (quantity > 0),
  roblox_username text,
  target_link text,
  notes text,
  role_at_order text not null,
  unit_price numeric(14,2) not null,
  base_amount numeric(14,2) not null,
  role_discount numeric(14,2) not null default 0,
  voucher_discount numeric(14,2) not null default 0,
  voucher_id uuid references public.noxa_vouchers(id),
  total_amount numeric(14,2) not null,
  status text not null default 'menunggu_pembayaran'
    check (status in ('menunggu_pembayaran','menunggu_verifikasi','menunggu_antrean','diterima','diproses','selesai','ditolak','dibatalkan')),
  priority smallint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.noxa_order_status_history (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.noxa_orders(id) on delete cascade,
  changed_by uuid references auth.users(id),
  old_status text,
  new_status text not null,
  note text,
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_wallets (
  user_id uuid primary key references auth.users(id) on delete cascade,
  balance numeric(14,2) not null default 0 check (balance >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.noxa_wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id),
  type text not null check (type in ('topup','payment','refund','admin_adjustment')),
  amount numeric(14,2) not null check (amount > 0),
  balance_before numeric(14,2) not null,
  balance_after numeric(14,2) not null,
  reference_id uuid,
  description text not null default '',
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_topups (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id),
  amount numeric(14,2) not null check (amount > 0),
  payment_method text not null check (payment_method in ('qris','dana')),
  proof_url text,
  status text not null default 'menunggu_verifikasi'
    check (status in ('menunggu_verifikasi','diterima','ditolak')),
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.noxa_orders(id),
  user_id uuid not null references auth.users(id),
  method text not null check (method in ('qris','dana','saldo')),
  amount numeric(14,2) not null check (amount > 0),
  proof_url text,
  status text not null default 'menunggu_verifikasi'
    check (status in ('menunggu_verifikasi','terverifikasi','ditolak')),
  verified_by uuid references auth.users(id),
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_voucher_redemptions (
  id uuid primary key default gen_random_uuid(),
  voucher_id uuid not null references public.noxa_vouchers(id),
  user_id uuid not null references auth.users(id),
  order_id uuid references public.noxa_orders(id),
  discount_amount numeric(14,2) not null,
  created_at timestamptz not null default now(),
  unique(voucher_id,user_id,order_id)
);

create table if not exists public.noxa_announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null default '',
  pages jsonb not null default '[]'::jsonb,
  image_url text,
  is_active boolean not null default true,
  starts_at timestamptz,
  ends_at timestamptz,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_announcement_reads (
  announcement_id uuid not null references public.noxa_announcements(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key(announcement_id,user_id)
);

create table if not exists public.noxa_popups (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null default '',
  image_url text,
  audience text not null default 'all' check (audience in ('all','users','admins','targeted')),
  target_user_ids uuid[] not null default '{}',
  is_active boolean not null default true,
  starts_at timestamptz,
  expires_at timestamptz,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_popup_recipients (
  popup_id uuid not null references public.noxa_popups(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  dismissed_at timestamptz,
  primary key(popup_id,user_id)
);

create table if not exists public.noxa_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  title text not null,
  body text not null default '',
  kind text not null default 'info',
  data jsonb not null default '{}'::jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_support_conversations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id),
  subject text not null default 'Customer Service',
  status text not null default 'open' check (status in ('open','resolved')),
  assigned_admin uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.noxa_support_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.noxa_support_conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id),
  message text not null default '',
  image_url text,
  created_at timestamptz not null default now(),
  check (length(message) > 0 or image_url is not null)
);

create table if not exists public.noxa_ratings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id),
  order_id uuid not null unique references public.noxa_orders(id),
  stars smallint not null check (stars between 1 and 5),
  review text not null default '',
  is_published boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_site_settings (
  key text primary key,
  value jsonb not null,
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);

create table if not exists public.noxa_visits (
  id bigint generated always as identity primary key,
  user_id uuid references auth.users(id) on delete set null,
  session_key text,
  path text not null default '/',
  visited_at timestamptz not null default now()
);

create table if not exists public.noxa_maintenance_settings (
  id boolean primary key default true check (id),
  enabled boolean not null default false,
  reason text not null default '',
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);

create table if not exists public.noxa_admin_audit_logs (
  id bigint generated always as identity primary key,
  admin_id uuid references auth.users(id),
  action text not null,
  entity text not null,
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.noxa_official_links (
  id uuid primary key default gen_random_uuid(),
  label text not null,
  url text not null,
  platform text not null,
  is_active boolean not null default true,
  sort_order integer not null default 100
);

create index if not exists noxa_orders_user_created_idx on public.noxa_orders(user_id,created_at desc);
create index if not exists noxa_orders_queue_idx on public.noxa_orders(status,priority desc,created_at);
create index if not exists noxa_payments_order_idx on public.noxa_payments(order_id,created_at desc);
create index if not exists noxa_topups_user_idx on public.noxa_topups(user_id,created_at desc);
create index if not exists noxa_support_messages_conversation_idx on public.noxa_support_messages(conversation_id,created_at);
create index if not exists noxa_notifications_user_idx on public.noxa_notifications(user_id,created_at desc);
create index if not exists noxa_visits_date_idx on public.noxa_visits(visited_at desc);
create index if not exists noxa_ratings_published_idx on public.noxa_ratings(is_published,created_at desc);

create or replace function public.noxa_is_admin()
returns boolean language sql stable security definer set search_path=public,auth as $$
  select exists(select 1 from public.noxa_profiles p where p.id=auth.uid() and p.role='admin');
$$;

create or replace function public.noxa_touch_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at=now(); return new; end $$;

create or replace function public.noxa_new_user()
returns trigger language plpgsql security definer set search_path=public,auth as $$
begin
  insert into public.noxa_profiles(id,email,display_name)
  values(new.id,new.email,coalesce(new.raw_user_meta_data->>'display_name',''))
  on conflict(id) do update set email=excluded.email;
  insert into public.noxa_wallets(user_id) values(new.id) on conflict(user_id) do nothing;
  return new;
end $$;

drop trigger if exists noxa_auth_user_created on auth.users;
create trigger noxa_auth_user_created after insert on auth.users
for each row execute function public.noxa_new_user();

drop trigger if exists noxa_profiles_touch on public.noxa_profiles;
create trigger noxa_profiles_touch before update on public.noxa_profiles
for each row execute function public.noxa_touch_updated_at();
drop trigger if exists noxa_products_touch on public.noxa_products;
create trigger noxa_products_touch before update on public.noxa_products
for each row execute function public.noxa_touch_updated_at();
drop trigger if exists noxa_orders_touch on public.noxa_orders;
create trigger noxa_orders_touch before update on public.noxa_orders
for each row execute function public.noxa_touch_updated_at();

create or replace function public.noxa_create_order(
  p_product_id uuid, p_quantity integer, p_roblox_username text default null,
  p_target_link text default null, p_notes text default null, p_voucher_code text default null
) returns uuid language plpgsql security definer set search_path=public,auth as $$
declare
  v_product public.noxa_products%rowtype;
  v_role text;
  v_base numeric(14,2);
  v_role_discount numeric(14,2):=0;
  v_voucher_discount numeric(14,2):=0;
  v_total numeric(14,2);
  v_voucher public.noxa_vouchers%rowtype;
  v_order_id uuid;
begin
  if auth.uid() is null then raise exception 'Silakan login terlebih dahulu'; end if;
  if p_quantity is null or p_quantity<1 then raise exception 'Jumlah tidak valid'; end if;
  select * into v_product from public.noxa_products where id=p_product_id and is_active=true;
  if not found then raise exception 'Produk tidak tersedia'; end if;
  if p_quantity<v_product.min_quantity or (v_product.max_quantity is not null and p_quantity>v_product.max_quantity) then raise exception 'Jumlah di luar batas produk'; end if;
  if v_product.requires_roblox_username and coalesce(trim(p_roblox_username),'')='' then raise exception 'Username Roblox wajib diisi'; end if;
  if v_product.requires_target_link and coalesce(trim(p_target_link),'')='' then raise exception 'Link target wajib diisi'; end if;
  select role into v_role from public.noxa_profiles where id=auth.uid();
  v_role:=coalesce(v_role,'user');
  v_base:=v_product.price*p_quantity;
  if v_role='subscriber' then v_role_discount:=round(v_base*0.02,2);
  elsif v_role='vip' then v_role_discount:=round(v_base*0.20,2);
  elsif v_role='reseller' then
    select coalesce((value->>'reseller_discount')::numeric,0) into v_role_discount from public.noxa_site_settings where key='role_pricing';
    v_role_discount:=round(v_base*least(greatest(coalesce(v_role_discount,0),0),100)/100,2);
  end if;
  v_total:=greatest(v_base-v_role_discount,0);
  if nullif(trim(p_voucher_code),'') is not null then
    select * into v_voucher from public.noxa_vouchers
    where upper(code)=upper(trim(p_voucher_code)) and is_active
      and (starts_at is null or starts_at<=now()) and (expires_at is null or expires_at>now())
      and v_total>=min_order and (usage_limit is null or used_count<usage_limit);
    if not found then raise exception 'Voucher tidak valid atau sudah habis'; end if;
    if (select count(*) from public.noxa_voucher_redemptions where voucher_id=v_voucher.id and user_id=auth.uid())>=v_voucher.per_user_limit then raise exception 'Batas penggunaan voucher tercapai'; end if;
    if v_voucher.discount_type='percent' then v_voucher_discount:=round(v_total*v_voucher.discount_value/100,2); else v_voucher_discount:=v_voucher.discount_value; end if;
    if v_voucher.max_discount is not null then v_voucher_discount:=least(v_voucher_discount,v_voucher.max_discount); end if;
    v_voucher_discount:=least(v_total,greatest(v_voucher_discount,0));
    v_total:=greatest(v_total-v_voucher_discount,0);
  end if;
  insert into public.noxa_orders(user_id,product_id,product_name,product_category,quantity,roblox_username,target_link,notes,role_at_order,unit_price,base_amount,role_discount,voucher_discount,voucher_id,total_amount,priority)
  values(auth.uid(),v_product.id,v_product.name,v_product.category,p_quantity,nullif(trim(p_roblox_username),''),nullif(trim(p_target_link),''),p_notes,v_role,v_product.price,v_base,v_role_discount,v_voucher_discount,v_voucher.id,v_total,case when v_role='vip' then 100 else 0 end)
  returning id into v_order_id;
  insert into public.noxa_order_status_history(order_id,changed_by,new_status,note)
  values(v_order_id,auth.uid(),'menunggu_pembayaran','Pesanan dibuat');
  if v_voucher.id is not null then
    insert into public.noxa_voucher_redemptions(voucher_id,user_id,order_id,discount_amount)
    values(v_voucher.id,auth.uid(),v_order_id,v_voucher_discount);
    update public.noxa_vouchers set used_count=used_count+1 where id=v_voucher.id;
  end if;
  return v_order_id;
end $$;

create or replace function public.noxa_admin_set_order_status(p_order_id uuid,p_status text,p_note text default null)
returns boolean language plpgsql security definer set search_path=public,auth as $$
declare v_old text;
begin
  if not public.noxa_is_admin() then raise exception 'Akses admin diperlukan'; end if;
  if p_status not in ('menunggu_verifikasi','menunggu_antrean','diterima','diproses','selesai','ditolak','dibatalkan') then raise exception 'Status tidak valid'; end if;
  select status into v_old from public.noxa_orders where id=p_order_id for update;
  if not found then raise exception 'Pesanan tidak ditemukan'; end if;
  update public.noxa_orders set status=p_status where id=p_order_id;
  insert into public.noxa_order_status_history(order_id,changed_by,old_status,new_status,note)
  values(p_order_id,auth.uid(),v_old,p_status,p_note);
  return true;
end $$;

create or replace function public.noxa_admin_verify_payment(p_payment_id uuid,p_approve boolean)
returns boolean language plpgsql security definer set search_path=public,auth as $$
declare v_payment public.noxa_payments%rowtype;
begin
  if not public.noxa_is_admin() then raise exception 'Akses admin diperlukan'; end if;
  select * into v_payment from public.noxa_payments where id=p_payment_id for update;
  if not found then raise exception 'Pembayaran tidak ditemukan'; end if;
  if v_payment.status<>'menunggu_verifikasi' then raise exception 'Pembayaran sudah ditinjau'; end if;
  update public.noxa_payments set status=case when p_approve then 'terverifikasi' else 'ditolak' end,verified_by=auth.uid(),verified_at=now() where id=p_payment_id;
  update public.noxa_orders set status=case when p_approve then 'menunggu_antrean' else 'ditolak' end where id=v_payment.order_id;
  insert into public.noxa_order_status_history(order_id,changed_by,new_status,note)
  values(v_payment.order_id,auth.uid(),case when p_approve then 'menunggu_antrean' else 'ditolak' end,'Verifikasi pembayaran admin');
  return true;
end $$;

create or replace function public.noxa_wallet_pay_order(p_order_id uuid)
returns uuid language plpgsql security definer set search_path=public,auth as $$
declare v_order public.noxa_orders%rowtype; v_wallet public.noxa_wallets%rowtype; v_payment uuid;
begin
  if auth.uid() is null then raise exception 'Harus login'; end if;
  select * into v_order from public.noxa_orders where id=p_order_id and user_id=auth.uid() for update;
  if not found or v_order.status<>'menunggu_pembayaran' then raise exception 'Pesanan tidak dapat dibayar'; end if;
  select * into v_wallet from public.noxa_wallets where user_id=auth.uid() for update;
  if v_wallet.balance<v_order.total_amount then raise exception 'Saldo tidak cukup'; end if;
  update public.noxa_wallets set balance=balance-v_order.total_amount,updated_at=now() where user_id=auth.uid();
  insert into public.noxa_wallet_transactions(user_id,type,amount,balance_before,balance_after,reference_id,description)
  values(auth.uid(),'payment',v_order.total_amount,v_wallet.balance,v_wallet.balance-v_order.total_amount,v_order.id,'Pembayaran pesanan');
  insert into public.noxa_payments(order_id,user_id,method,amount,status,verified_at)
  values(v_order.id,auth.uid(),'saldo',v_order.total_amount,'terverifikasi',now()) returning id into v_payment;
  update public.noxa_orders set status='menunggu_antrean' where id=v_order.id;
  insert into public.noxa_order_status_history(order_id,changed_by,old_status,new_status,note)
  values(v_order.id,auth.uid(),'menunggu_pembayaran','menunggu_antrean','Dibayar menggunakan saldo');
  return v_payment;
end $$;

create or replace function public.noxa_admin_adjust_wallet(p_user_id uuid,p_amount numeric,p_description text)
returns numeric language plpgsql security definer set search_path=public,auth as $$
declare v_before numeric; v_after numeric;
begin
  if not public.noxa_is_admin() then raise exception 'Akses admin diperlukan'; end if;
  if p_amount=0 then raise exception 'Nominal tidak boleh nol'; end if;
  insert into public.noxa_wallets(user_id) values(p_user_id) on conflict(user_id) do nothing;
  select balance into v_before from public.noxa_wallets where user_id=p_user_id for update;
  v_after:=v_before+p_amount;
  if v_after<0 then raise exception 'Saldo tidak mencukupi'; end if;
  update public.noxa_wallets set balance=v_after,updated_at=now() where user_id=p_user_id;
  insert into public.noxa_wallet_transactions(user_id,type,amount,balance_before,balance_after,description,created_by)
  values(p_user_id,'admin_adjustment',abs(p_amount),v_before,v_after,p_description,auth.uid());
  return v_after;
end $$;

-- RLS aktif di semua tabel aplikasi. Hak akses tulis yang sensitif lewat RPC admin.
do $$
declare t text;
begin
 foreach t in array array[
 'noxa_profiles','noxa_products','noxa_vouchers','noxa_orders','noxa_order_status_history',
 'noxa_wallets','noxa_wallet_transactions','noxa_topups','noxa_payments',
 'noxa_voucher_redemptions','noxa_announcements','noxa_announcement_reads','noxa_popups',
 'noxa_popup_recipients','noxa_notifications','noxa_support_conversations','noxa_support_messages',
 'noxa_ratings','noxa_site_settings','noxa_visits','noxa_maintenance_settings',
 'noxa_admin_audit_logs','noxa_official_links'
 ] loop execute format('alter table public.%I enable row level security',t); end loop;
end $$;

create policy noxa_profiles_read_self_or_admin on public.noxa_profiles for select to authenticated using (id=auth.uid() or public.noxa_is_admin());
create policy noxa_profiles_admin_update on public.noxa_profiles for update to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_products_public_read on public.noxa_products for select to anon,authenticated using (is_active or public.noxa_is_admin());
create policy noxa_products_admin_all on public.noxa_products for all to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_vouchers_admin_all on public.noxa_vouchers for all to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_orders_read_owner_admin on public.noxa_orders for select to authenticated using (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_orders_admin_update on public.noxa_orders for update to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_order_history_read_owner_admin on public.noxa_order_status_history for select to authenticated using (exists(select 1 from public.noxa_orders o where o.id=order_id and (o.user_id=auth.uid() or public.noxa_is_admin())));
create policy noxa_wallets_read_owner_admin on public.noxa_wallets for select to authenticated using (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_wallet_tx_read_owner_admin on public.noxa_wallet_transactions for select to authenticated using (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_topups_read_owner_admin on public.noxa_topups for select to authenticated using (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_topups_insert_owner on public.noxa_topups for insert to authenticated with check (user_id=auth.uid() and status='menunggu_verifikasi');
create policy noxa_topups_admin_update on public.noxa_topups for update to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_payments_read_owner_admin on public.noxa_payments for select to authenticated using (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_payments_insert_owner on public.noxa_payments for insert to authenticated with check (user_id=auth.uid() and status='menunggu_verifikasi' and method in ('qris','dana'));
create policy noxa_payments_admin_update on public.noxa_payments for update to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_voucher_redemptions_read_owner_admin on public.noxa_voucher_redemptions for select to authenticated using (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_announcements_read on public.noxa_announcements for select to anon,authenticated using ((is_active and (starts_at is null or starts_at<=now()) and (ends_at is null or ends_at>now())) or public.noxa_is_admin());
create policy noxa_announcements_admin_all on public.noxa_announcements for all to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_announcement_reads_self on public.noxa_announcement_reads for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
create policy noxa_popups_read on public.noxa_popups for select to authenticated using ((is_active and (expires_at is null or expires_at>now())) or public.noxa_is_admin());
create policy noxa_popups_admin_all on public.noxa_popups for all to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_popup_recipients_self on public.noxa_popup_recipients for all to authenticated using (user_id=auth.uid() or public.noxa_is_admin()) with check (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_notifications_self_admin on public.noxa_notifications for select to authenticated using (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_notifications_admin_insert on public.noxa_notifications for insert to authenticated with check (public.noxa_is_admin());
create policy noxa_notifications_self_update on public.noxa_notifications for update to authenticated using (user_id=auth.uid() or public.noxa_is_admin()) with check (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_support_conversations_owner_admin on public.noxa_support_conversations for select to authenticated using (user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_support_conversations_insert_self on public.noxa_support_conversations for insert to authenticated with check (user_id=auth.uid());
create policy noxa_support_conversations_admin_update on public.noxa_support_conversations for update to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_support_messages_owner_admin_read on public.noxa_support_messages for select to authenticated using (exists(select 1 from public.noxa_support_conversations c where c.id=conversation_id and (c.user_id=auth.uid() or public.noxa_is_admin())));
create policy noxa_support_messages_owner_insert on public.noxa_support_messages for insert to authenticated with check (sender_id=auth.uid() and exists(select 1 from public.noxa_support_conversations c where c.id=conversation_id and (c.user_id=auth.uid() or public.noxa_is_admin())));
create policy noxa_ratings_read_published on public.noxa_ratings for select to anon,authenticated using (is_published or user_id=auth.uid() or public.noxa_is_admin());
create policy noxa_ratings_insert_owner on public.noxa_ratings for insert to authenticated with check (user_id=auth.uid() and exists(select 1 from public.noxa_orders o where o.id=order_id and o.user_id=auth.uid() and o.status='selesai'));
create policy noxa_ratings_admin_update on public.noxa_ratings for update to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_settings_read on public.noxa_site_settings for select to anon,authenticated using (true);
create policy noxa_settings_admin_all on public.noxa_site_settings for all to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_visits_insert on public.noxa_visits for insert to anon,authenticated with check (user_id is null or user_id=auth.uid());
create policy noxa_visits_admin_read on public.noxa_visits for select to authenticated using (public.noxa_is_admin());
create policy noxa_maintenance_read on public.noxa_maintenance_settings for select to anon,authenticated using (true);
create policy noxa_maintenance_admin_all on public.noxa_maintenance_settings for all to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());
create policy noxa_audit_admin_read on public.noxa_admin_audit_logs for select to authenticated using (public.noxa_is_admin());
create policy noxa_audit_admin_insert on public.noxa_admin_audit_logs for insert to authenticated with check (public.noxa_is_admin());
create policy noxa_official_links_public_read on public.noxa_official_links for select to anon,authenticated using (is_active or public.noxa_is_admin());
create policy noxa_official_links_admin_all on public.noxa_official_links for all to authenticated using (public.noxa_is_admin()) with check (public.noxa_is_admin());

grant usage on schema public to anon,authenticated;
grant select on public.noxa_products,public.noxa_announcements,public.noxa_site_settings,public.noxa_maintenance_settings,public.noxa_official_links,public.noxa_ratings to anon,authenticated;
grant select,update on public.noxa_profiles to authenticated;
grant select on public.noxa_orders,public.noxa_order_status_history,public.noxa_wallets,public.noxa_wallet_transactions,public.noxa_topups,public.noxa_payments,public.noxa_voucher_redemptions,public.noxa_notifications,public.noxa_support_conversations,public.noxa_support_messages to authenticated;
grant insert on public.noxa_orders,public.noxa_topups,public.noxa_payments,public.noxa_support_conversations,public.noxa_support_messages,public.noxa_ratings,public.noxa_announcement_reads,public.noxa_visits to authenticated;
grant update on public.noxa_notifications,public.noxa_announcement_reads,public.noxa_popup_recipients to authenticated;
grant execute on function public.noxa_is_admin() to anon,authenticated;
grant execute on function public.noxa_create_order(uuid,integer,text,text,text,text) to authenticated;
grant execute on function public.noxa_wallet_pay_order(uuid) to authenticated;
grant execute on function public.noxa_admin_set_order_status(uuid,text,text) to authenticated;
grant execute on function public.noxa_admin_verify_payment(uuid,boolean) to authenticated;
grant execute on function public.noxa_admin_adjust_wallet(uuid,numeric,text) to authenticated;

insert into public.noxa_site_settings(key,value) values
 ('role_pricing','{"subscriber_discount":2,"reseller_discount":0,"vip_discount":20,"reseller_upgrade_price":5000,"vip_upgrade_price":15000}'::jsonb),
 ('payment_estimate_minutes','20'::jsonb),
 ('payment_methods','{"qris":true,"dana":true,"wallet":true}'::jsonb),
 ('store_identity','{"name":"NOXA FOLLOWERS IND","tiktok":"fsinoxa","instagram":"storebyfahri","whatsapp":""}'::jsonb)
on conflict(key) do nothing;

insert into public.noxa_maintenance_settings(id,enabled,reason)
values(true,false,'') on conflict(id) do nothing;

insert into public.noxa_official_links(label,url,platform,sort_order)
select 'TikTok','https://www.tiktok.com/@fsinoxa','tiktok',10
where not exists(select 1 from public.noxa_official_links where platform='tiktok');
insert into public.noxa_official_links(label,url,platform,sort_order)
select 'Instagram','https://www.instagram.com/storebyfahri/','instagram',20
where not exists(select 1 from public.noxa_official_links where platform='instagram');

-- Storage buckets untuk bukti bayar, avatar, pengumuman, dan chat.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values
 ('noxa-payment-proofs','noxa-payment-proofs',false,5242880,array['image/jpeg','image/png','image/webp']),
 ('noxa-announcements','noxa-announcements',true,5242880,array['image/jpeg','image/png','image/webp','image/gif']),
 ('noxa-chat-media','noxa-chat-media',false,5242880,array['image/jpeg','image/png','image/webp']),
 ('noxa-avatars','noxa-avatars',true,2097152,array['image/jpeg','image/png','image/webp'])
on conflict(id) do nothing;

create policy noxa_storage_public_images on storage.objects for select to anon,authenticated
using(bucket_id in ('noxa-announcements','noxa-avatars'));
create policy noxa_storage_owner_upload on storage.objects for insert to authenticated
with check(bucket_id in ('noxa-payment-proofs','noxa-chat-media','noxa-avatars') and (storage.foldername(name))[1]=auth.uid()::text);
create policy noxa_storage_owner_read on storage.objects for select to authenticated
using(bucket_id in ('noxa-payment-proofs','noxa-chat-media') and (storage.foldername(name))[1]=auth.uid()::text);
create policy noxa_storage_admin_all on storage.objects for all to authenticated
using(bucket_id in ('noxa-payment-proofs','noxa-announcements','noxa-chat-media','noxa-avatars') and public.noxa_is_admin())
with check(bucket_id in ('noxa-payment-proofs','noxa-announcements','noxa-chat-media','noxa-avatars') and public.noxa_is_admin());

notify pgrst,'reload schema';
commit;

-- WAJIB: setelah akun pemilik dibuat melalui halaman Daftar, jadikan admin:
-- update public.noxa_profiles set role='admin' where email='EMAIL_ADMIN_NOXA';
-- Jangan jalankan contoh tersebut sebelum mengganti email dengan email akun sendiri.

-- NOXA: secure top-up creation and admin review.
begin;
create or replace function public.noxa_create_topup(p_amount numeric,p_payment_method text,p_proof_url text)
returns uuid language plpgsql security definer set search_path=public,auth as $$
declare v_id uuid;
begin
 if auth.uid() is null then raise exception 'Silakan login terlebih dahulu'; end if;
 if p_amount is null or p_amount<1000 then raise exception 'Minimal isi saldo Rp1.000'; end if;
 if p_payment_method not in ('qris','dana') then raise exception 'Metode pembayaran tidak valid'; end if;
 if coalesce(trim(p_proof_url),'')='' or split_part(p_proof_url,'/',1)<>auth.uid()::text then raise exception 'Path bukti pembayaran tidak valid'; end if;
 insert into public.noxa_topups(user_id,amount,payment_method,proof_url,status)
 values(auth.uid(),p_amount,p_payment_method,p_proof_url,'menunggu_verifikasi') returning id into v_id;
 return v_id;
end $$;

create or replace function public.noxa_admin_review_topup(p_topup_id uuid,p_approve boolean)
returns boolean language plpgsql security definer set search_path=public,auth as $$
declare v public.noxa_topups%rowtype; b numeric(14,2); a numeric(14,2);
begin
 if not public.noxa_is_admin() then raise exception 'Akses admin diperlukan'; end if;
 select * into v from public.noxa_topups where id=p_topup_id for update;
 if not found then raise exception 'Permintaan isi saldo tidak ditemukan'; end if;
 if v.status<>'menunggu_verifikasi' then raise exception 'Permintaan isi saldo sudah ditinjau'; end if;
 if p_approve then
  insert into public.noxa_wallets(user_id,balance) values(v.user_id,0) on conflict(user_id) do nothing;
  select balance into b from public.noxa_wallets where user_id=v.user_id for update;
  a:=b+v.amount;
  update public.noxa_wallets set balance=a,updated_at=now() where user_id=v.user_id;
  insert into public.noxa_wallet_transactions(user_id,type,amount,balance_before,balance_after,reference_id,description,created_by)
  values(v.user_id,'topup',v.amount,b,a,v.id,'Isi saldo disetujui admin',auth.uid());
 end if;
 update public.noxa_topups set status=case when p_approve then 'diterima' else 'ditolak' end,reviewed_by=auth.uid(),reviewed_at=now() where id=p_topup_id;
 insert into public.noxa_notifications(user_id,title,body,kind,data)
 values(v.user_id,case when p_approve then 'Isi saldo diterima' else 'Isi saldo ditolak' end,
 case when p_approve then 'Saldo akun berhasil ditambahkan.' else 'Permintaan isi saldo kamu ditolak admin.' end,
 'topup',jsonb_build_object('topup_id',v.id,'amount',v.amount));
 insert into public.noxa_admin_audit_logs(admin_id,action,entity,entity_id,details)
 values(auth.uid(),case when p_approve then 'approve_topup' else 'reject_topup' end,'topup',v.id::text,jsonb_build_object('amount',v.amount,'user_id',v.user_id));
 return true;
end $$;

revoke all on function public.noxa_create_topup(numeric,text,text) from public,anon;
revoke all on function public.noxa_admin_review_topup(uuid,boolean) from public,anon;
grant execute on function public.noxa_create_topup(numeric,text,text) to authenticated;
grant execute on function public.noxa_admin_review_topup(uuid,boolean) to authenticated;

-- Prevent direct browser status manipulation; only the security-definer RPC reviews top-ups.
drop policy if exists noxa_topups_insert_owner on public.noxa_topups;
drop policy if exists noxa_topups_admin_update on public.noxa_topups;
drop policy if exists noxa_topups_read_owner_admin on public.noxa_topups;
create policy noxa_topups_read_owner_admin on public.noxa_topups
for select to authenticated using(user_id=auth.uid() or public.noxa_is_admin());

notify pgrst,'reload schema';
commit;

-- Setelah akun pemilik dibuat melalui Daftar, jadikan admin satu kali:
-- update public.noxa_profiles set role='admin' where email='EMAIL_ADMIN_NOXA';
