-- ZAIN admin Settings page support (Nov 30, 2026):
-- 1) admins can insert/delete staff rows directly from the app
-- 2) zain_admin_delete_user removes a member from public.staff AND auth.users
-- Safe to run repeatedly.

create or replace function public.zain_is_active_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists(select 1 from public.staff
    where user_id = (select auth.uid()) and active = true and role = 'admin');
$$;
revoke all on function public.zain_is_active_admin() from public;
grant execute on function public.zain_is_active_admin() to authenticated;

alter table public.staff enable row level security;

drop policy if exists zain_staff_select on public.staff;
create policy zain_staff_select on public.staff for select to authenticated
using (user_id = (select auth.uid()) or (select public.zain_is_active_admin()));

drop policy if exists zain_staff_admin_update on public.staff;
create policy zain_staff_admin_update on public.staff for update to authenticated
using ((select public.zain_is_active_admin()))
with check ((select public.zain_is_active_admin()));

drop policy if exists zain_staff_admin_insert on public.staff;
create policy zain_staff_admin_insert on public.staff for insert to authenticated
with check ((select public.zain_is_active_admin()));

drop policy if exists zain_staff_admin_delete on public.staff;
create policy zain_staff_admin_delete on public.staff for delete to authenticated
using ((select public.zain_is_active_admin()));

create or replace function public.zain_admin_delete_user(p_user_id uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not (select public.zain_is_active_admin()) then
    raise exception 'only an active admin can delete staff';
  end if;
  if p_user_id = (select auth.uid()) then
    raise exception 'you cannot delete your own account';
  end if;
  delete from public.staff where user_id = p_user_id;
  delete from auth.users where id = p_user_id;
end;
$$;
revoke all on function public.zain_admin_delete_user(uuid) from public;
grant execute on function public.zain_admin_delete_user(uuid) to authenticated;
