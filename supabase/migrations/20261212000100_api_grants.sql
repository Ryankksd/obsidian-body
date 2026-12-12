-- Permissões explícitas da Data API.
-- Projetos novos do Supabase podem vir com "Grant API access to new tables
-- automatically" desligado; sem estes GRANTs o app não acessa as tabelas.
-- O RLS (migração inicial) continua limitando cada usuário às próprias linhas.

grant usage on schema public to authenticated, service_role;

grant select, insert, update, delete on table
  public.profiles,
  public.exercises,
  public.routines,
  public.workout_templates,
  public.template_exercises,
  public.workout_sessions,
  public.session_sets,
  public.body_measurements,
  public.nutrition_logs,
  public.vulkan_conversations,
  public.vulkan_messages
to authenticated;

grant select on table public.ai_usage to authenticated;

-- Edge Functions (service role): contador de uso da IA e exclusão de conta.
grant all on all tables in schema public to service_role;

-- Visitantes sem login não acessam nada.
revoke all on all tables in schema public from anon;
