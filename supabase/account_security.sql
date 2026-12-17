-- Shadow Space: seguridad de perfiles, retiros y eliminación de cuentas secundarias.
-- Ejecutar UNA VEZ en Supabase > SQL Editor después de schema.sql y tasks.sql.
-- No se necesita service_role en el navegador.

-- No permitir solicitudes de retiro sin perfil completo y correo confirmado.
create or replace function public.guard_withdrawal_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles%rowtype;
  v_email_confirmed_at timestamptz;
  v_pending_email text;
begin
  if auth.uid() is null or new.user_id <> auth.uid() then
    raise exception 'No autorizado';
  end if;

  select * into v_profile
  from public.profiles
  where id = new.user_id;

  if not found
     or length(trim(coalesce(v_profile.full_name, ''))) < 3
     or coalesce(v_profile.username, '') !~ '^[a-z0-9._]{3,24}$'
     or coalesce(v_profile.phone, '') !~ '^9[0-9]{8}$' then
    raise exception 'Completa nombre, usuario y celular en Editar perfil antes de retirar';
  end if;

  select email_confirmed_at, email_change
  into v_email_confirmed_at, v_pending_email
  from auth.users
  where id = new.user_id;

  if v_email_confirmed_at is null or coalesce(v_pending_email, '') <> '' then
    raise exception 'Verifica el correo actual en Editar perfil antes de retirar';
  end if;

  return new;
end;
$$;

drop trigger if exists check_withdrawal_profile on public.withdrawal_requests;
create trigger check_withdrawal_profile
before insert on public.withdrawal_requests
for each row execute function public.guard_withdrawal_profile();

-- Eliminar cuentas secundarias desde el panel propietario.
-- La función elimina auth.users; los perfiles y datos relacionados se eliminan
-- mediante las claves foráneas ON DELETE CASCADE ya definidas en schema.sql.
create or replace function public.admin_delete_user(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_role text;
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'No autorizado';
  end if;

  if p_user_id = auth.uid() then
    raise exception 'No puedes eliminar tu propia cuenta desde este panel';
  end if;

  select role into v_role
  from public.profiles
  where id = p_user_id
  for update;

  if not found then
    raise exception 'La cuenta no existe';
  end if;

  if v_role = 'admin' then
    raise exception 'Las cuentas administrativas están protegidas';
  end if;

  update public.task_claims set reviewed_by = null where reviewed_by = p_user_id;

  delete from auth.users where id = p_user_id;

  if not found then
    raise exception 'No se pudo eliminar la cuenta de autenticación';
  end if;
end;
$$;

revoke all on function public.admin_delete_user(uuid) from public;
grant execute on function public.admin_delete_user(uuid) to authenticated;

-- Mantener la función de validación fuera del acceso directo de clientes.
revoke all on function public.guard_withdrawal_profile() from public;
