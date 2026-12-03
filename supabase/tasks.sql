-- Shadow Space: flujo seguro de entrega y aprobación de tareas
-- Ejecutar después de schema.sql en Supabase SQL Editor.
create table if not exists public.task_claims (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete restrict,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  unique(task_id,user_id)
);

alter table public.task_claims enable row level security;

drop policy if exists "Users read own task claims; admins read all" on public.task_claims;
create policy "Users read own task claims; admins read all"
on public.task_claims for select to authenticated
using (user_id = auth.uid() or public.is_admin());

drop policy if exists "Users submit own task claims" on public.task_claims;
create policy "Users submit own task claims"
on public.task_claims for insert to authenticated
with check (
  user_id = auth.uid()
  and status = 'pending'
  and exists(select 1 from public.tasks t where t.id = task_id and t.active = true)
);

drop policy if exists "Admins manage task claims" on public.task_claims;
create policy "Admins manage task claims"
on public.task_claims for all to authenticated
using (public.is_admin()) with check (public.is_admin());

grant select, insert on public.task_claims to authenticated;

create or replace function public.review_task_claim(p_claim_id uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_claim public.task_claims%rowtype;
  v_reward numeric(12,2);
begin
  if not public.is_admin() then
    raise exception 'No autorizado';
  end if;

  select * into v_claim
  from public.task_claims
  where id = p_claim_id
  for update;

  if not found then raise exception 'Solicitud no encontrada'; end if;
  if v_claim.status <> 'pending' then raise exception 'La solicitud ya fue revisada'; end if;

  if p_approve then
    select reward into v_reward from public.tasks where id = v_claim.task_id and active = true;
    if v_reward is null then raise exception 'La tarea ya no está disponible'; end if;

    insert into public.wallet_transactions(user_id, amount, kind, description)
    values(v_claim.user_id, v_reward, 'reward', 'Recompensa aprobada por tarea ' || v_claim.task_id);

    update public.task_claims
    set status = 'approved', reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_claim_id;
  else
    update public.task_claims
    set status = 'rejected', reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_claim_id;
  end if;
end;
$$;

revoke all on function public.review_task_claim(uuid, boolean) from public;
grant execute on function public.review_task_claim(uuid, boolean) to authenticated;

create or replace view public.wallet_balances
with (security_invoker = true)
as
select p.id as user_id, coalesce(sum(w.amount),0)::numeric(12,2) as balance
from public.profiles p
left join public.wallet_transactions w on w.user_id = p.id
group by p.id;

grant select on public.wallet_balances to authenticated;
