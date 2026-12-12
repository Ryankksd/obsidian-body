-- OBSIDIAN BODY — schema inicial
-- Todas as tabelas de dados do usuário têm RLS: cada usuário só enxerga as próprias linhas.
-- IDs são gerados no cliente (UUID v4 em texto) para permitir o modo offline-first.

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Função utilitária: updated_at automático (o cliente também envia o valor,
-- mas o servidor garante monotonicidade para a sincronização incremental).
-- ---------------------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  -- O relógio do servidor é a fonte da verdade para a marca d'água de sync.
  new.updated_at := clock_timestamp();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Perfil
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null default '',
  goal text not null default 'hypertrophy',
  unit text not null default 'kg',
  rest_seconds integer not null default 90,
  kcal_goal integer not null default 2500,
  protein_goal integer not null default 160,
  carbs_goal integer not null default 280,
  fat_goal integer not null default 70,
  water_goal_ml integer not null default 3000,
  ai_context_allowed boolean not null default true,
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

-- Cria o perfil automaticamente no cadastro.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, user_id, name)
  values (
    new.id,
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name', split_part(new.email, '@', 1))
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Tabelas sincronizadas (espelham o banco local Drift)
-- ---------------------------------------------------------------------------
create table if not exists public.exercises (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  muscle text not null,
  secondary_muscles text not null default '',
  equipment text not null,
  instructions text not null default '',
  is_custom boolean not null default true,
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

create table if not exists public.routines (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  description text not null default '',
  position integer not null default 0,
  created_by_ai boolean not null default false,
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

create table if not exists public.workout_templates (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  routine_id text not null,
  name text not null,
  position integer not null default 0,
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

create table if not exists public.template_exercises (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  template_id text not null,
  exercise_id text not null,
  position integer not null default 0,
  sets_json text not null default '[]',
  notes text not null default '',
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

create table if not exists public.workout_sessions (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  template_id text,
  name text not null,
  started_at timestamptz not null,
  ended_at timestamptz,
  notes text not null default '',
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

create table if not exists public.session_sets (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  session_id text not null,
  exercise_id text not null,
  exercise_order integer not null default 0,
  set_index integer not null default 0,
  set_type text not null default 'normal',
  weight double precision not null default 0,
  reps integer not null default 0,
  rpe double precision,
  rir integer,
  done boolean not null default false,
  completed_at timestamptz,
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

create table if not exists public.body_measurements (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  date timestamptz not null,
  weight double precision,
  body_fat double precision,
  chest double precision,
  waist double precision,
  hips double precision,
  arm double precision,
  thigh double precision,
  calf double precision,
  neck double precision,
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

create table if not exists public.nutrition_logs (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  date timestamptz not null,
  label text not null default '',
  kcal integer not null default 0,
  protein integer not null default 0,
  carbs integer not null default 0,
  fat integer not null default 0,
  water_ml integer not null default 0,
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

create table if not exists public.vulkan_conversations (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null default 'Nova conversa',
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

create table if not exists public.vulkan_messages (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  conversation_id text not null,
  role text not null check (role in ('user', 'assistant')),
  content text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted boolean not null default false
);

-- Uso diário da IA (rate limit). Escrito apenas pela Edge Function (service role).
create table if not exists public.ai_usage (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null default current_date,
  count integer not null default 0,
  primary key (user_id, day)
);

-- ---------------------------------------------------------------------------
-- Índices para sincronização incremental
-- ---------------------------------------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array[
    'profiles', 'exercises', 'routines', 'workout_templates', 'template_exercises',
    'workout_sessions', 'session_sets', 'body_measurements', 'nutrition_logs',
    'vulkan_conversations', 'vulkan_messages'
  ]
  loop
    execute format('create index if not exists %I on public.%I (user_id, updated_at)', t || '_sync_idx', t);
    execute format('drop trigger if exists %I on public.%I', t || '_touch', t);
    execute format(
      'create trigger %I before insert or update on public.%I for each row execute function public.touch_updated_at()',
      t || '_touch', t
    );
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- Row Level Security: o usuário só lê/escreve as próprias linhas.
-- ---------------------------------------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array[
    'profiles', 'exercises', 'routines', 'workout_templates', 'template_exercises',
    'workout_sessions', 'session_sets', 'body_measurements', 'nutrition_logs',
    'vulkan_conversations', 'vulkan_messages'
  ]
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_select_own', t);
    execute format('drop policy if exists %I on public.%I', t || '_insert_own', t);
    execute format('drop policy if exists %I on public.%I', t || '_update_own', t);
    execute format('drop policy if exists %I on public.%I', t || '_delete_own', t);
    execute format(
      'create policy %I on public.%I for select to authenticated using ((select auth.uid()) = user_id)',
      t || '_select_own', t
    );
    execute format(
      'create policy %I on public.%I for insert to authenticated with check ((select auth.uid()) = user_id)',
      t || '_insert_own', t
    );
    execute format(
      'create policy %I on public.%I for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id)',
      t || '_update_own', t
    );
    execute format(
      'create policy %I on public.%I for delete to authenticated using ((select auth.uid()) = user_id)',
      t || '_delete_own', t
    );
  end loop;
end;
$$;

-- ai_usage: RLS ligada; o usuário pode apenas consultar o próprio uso.
alter table public.ai_usage enable row level security;
drop policy if exists ai_usage_select_own on public.ai_usage;
create policy ai_usage_select_own on public.ai_usage
  for select to authenticated using ((select auth.uid()) = user_id);

-- Incremento atômico usado pela Edge Function (somente service role).
create or replace function public.increment_ai_usage(p_user uuid, p_limit integer)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  new_count integer;
begin
  insert into public.ai_usage (user_id, day, count)
  values (p_user, current_date, 1)
  on conflict (user_id, day) do update set count = public.ai_usage.count + 1
  returning count into new_count;

  if new_count > p_limit then
    update public.ai_usage set count = count - 1 where user_id = p_user and day = current_date;
    return -1;
  end if;
  return new_count;
end;
$$;

revoke all on function public.increment_ai_usage(uuid, integer) from public, anon, authenticated;
grant execute on function public.increment_ai_usage(uuid, integer) to service_role;
