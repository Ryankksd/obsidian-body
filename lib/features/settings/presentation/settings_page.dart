import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/env.dart';
import '../../../core/providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../data/db/app_database.dart';
import '../../../data/sync/sync_service.dart';
import '../../auth/data/auth_failure.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/lock_page.dart';
import '../../workouts/domain/training_models.dart';
import '../../workouts/presentation/workouts_page.dart';
import '../../home/presentation/app_tour.dart';
import '../data/app_settings.dart';
import '../data/data_portability.dart';
import '../data/profile_repository.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final settings = ref.watch(appSettingsProvider);
    final user = ref.watch(currentUserProvider);
    final sync = ref.watch(syncControllerProvider);
    final profiles = ref.read(profileRepositoryProvider);
    final settingsN = ref.read(appSettingsProvider.notifier);
    final t = Theme.of(context).textTheme;

    return profile.when(
      loading: () => const LoadingState(),
      error: (e, _) => const ErrorState(),
      data: (p) => ListView(
        padding: Responsive.pagePadding(context),
        children: [
          PageBody(
            maxWidth: 820,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHeader(title: 'Configurações'),
                // ------------------------------------------------ Perfil
                const SectionHeader('Perfil'),
                ObsidianCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: const Text('Nome'),
                        subtitle: Text(p.name.isEmpty ? 'Toque para definir' : p.name),
                        onTap: () async {
                          final name = await promptText(context, title: 'Seu nome', label: 'Como o Vulkan deve te chamar?', initial: p.name);
                          if (name == null || name.trim().isEmpty) return;
                          await profiles.update(ProfilesCompanion(name: Value(name.trim())));
                          await ref.read(authRepositoryProvider).updateName(name).catchError((_) {});
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.flag_outlined),
                        title: const Text('Objetivo'),
                        subtitle: DropdownButton<String>(
                          isExpanded: true,
                          value: TrainingGoal.fromKey(p.goal).key,
                          underline: const SizedBox(),
                          items: [for (final g in TrainingGoal.values) DropdownMenuItem(value: g.key, child: Text(g.label))],
                          onChanged: (v) => profiles.update(ProfilesCompanion(goal: Value(v ?? p.goal))),
                        ),
                      ),
                      if (user != null && !user.isDemo)
                        ListTile(leading: const Icon(Icons.alternate_email), title: const Text('Conta'), subtitle: Text(user.email)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // ------------------------------------------------ Treino
                const SectionHeader('Treino'),
                ObsidianCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.scale_outlined),
                        title: const Text('Unidade de peso'),
                        trailing: SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: const [ButtonSegment(value: 'kg', label: Text('kg')), ButtonSegment(value: 'lb', label: Text('lb'))],
                          selected: {p.unit},
                          onSelectionChanged: (s) => profiles.update(ProfilesCompanion(unit: Value(s.first))),
                        ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.timer_outlined),
                        title: const Text('Descanso padrão'),
                        subtitle: Slider(
                          value: p.restSeconds.toDouble().clamp(30, 300),
                          min: 30,
                          max: 300,
                          divisions: 18,
                          label: Fmt.duration(Duration(seconds: p.restSeconds)),
                          onChanged: (v) => profiles.update(ProfilesCompanion(restSeconds: Value(v.round()))),
                        ),
                        trailing: Text(Fmt.duration(Duration(seconds: p.restSeconds)), style: t.titleMedium),
                      ),
                      ListTile(
                        leading: const Icon(Icons.horizontal_rule),
                        title: const Text('Peso da barra (calculadoras)'),
                        trailing: DropdownButton<double>(
                          value: settings.barWeight,
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(value: 20.0, child: Text('20 kg')),
                            DropdownMenuItem(value: 15.0, child: Text('15 kg')),
                            DropdownMenuItem(value: 10.0, child: Text('10 kg')),
                          ],
                          onChanged: (v) => settingsN.update((s) => s.copyWith(barWeight: v)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // ------------------------------------------------ Lembretes
                const SectionHeader('Lembretes'),
                const _RemindersCard(),
                const SizedBox(height: 20),
                // ------------------------------------------------ Aparência e segurança
                const SectionHeader('Aparência e segurança'),
                ObsidianCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.dark_mode_outlined),
                        title: const Text('Tema'),
                        subtitle: DropdownButton<ThemeMode>(
                          isExpanded: true,
                          value: settings.themeMode,
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(value: ThemeMode.dark, child: Text('Obsidiana (escuro)')),
                            DropdownMenuItem(value: ThemeMode.light, child: Text('Basalto (claro)')),
                            DropdownMenuItem(value: ThemeMode.system, child: Text('Sistema')),
                          ],
                          onChanged: (v) => settingsN.update((s) => s.copyWith(themeMode: v)),
                        ),
                      ),
                      SwitchListTile(
                        secondary: const Icon(Icons.fingerprint),
                        title: const Text('Desbloquear com biometria/PIN'),
                        subtitle: const Text('Digital no Android, Windows Hello no PC'),
                        value: settings.biometricLock,
                        onChanged: (v) async {
                          if (v) {
                            final bio = ref.read(biometricServiceProvider);
                            if (!await bio.isAvailable()) {
                              if (context.mounted) showSnack(context, 'Biometria/PIN indisponível neste dispositivo.', error: true);
                              return;
                            }
                            if (!await bio.authenticate(reason: 'Confirme para ativar o desbloqueio')) return;
                          }
                          await settingsN.update((s) => s.copyWith(biometricLock: v));
                        },
                      ),
                      SwitchListTile(
                        secondary: const Icon(Icons.visibility_outlined),
                        title: const Text('Vulkan pode ler meus dados'),
                        subtitle: const Text('Histórico, PRs, medidas e objetivo para respostas personalizadas'),
                        value: p.aiContextAllowed,
                        onChanged: (v) => profiles.update(ProfilesCompanion(aiContextAllowed: Value(v))),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // ------------------------------------------------ Dados
                const SectionHeader('Seus dados'),
                ObsidianCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      if (!Env.isDemo)
                        ListTile(
                          leading: Icon(
                            sync.status == SyncStatus.error ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
                            color: sync.status == SyncStatus.error ? AppColors.danger : AppColors.success,
                          ),
                          title: const Text('Sincronização'),
                          subtitle: Text(switch (sync.status) {
                            SyncStatus.syncing => 'Sincronizando…',
                            SyncStatus.offline => 'Offline — seus dados estão salvos no aparelho',
                            SyncStatus.error => 'Erro: ${sync.message ?? 'tente novamente'}',
                            _ => sync.lastSync == null ? 'Ainda não sincronizado' : 'Última: ${Fmt.short(sync.lastSync!)} ${Fmt.time(sync.lastSync!)}',
                          }),
                          trailing: IconButton(
                            icon: const Icon(Icons.sync),
                            onPressed: sync.status == SyncStatus.syncing ? null : () => ref.read(syncControllerProvider.notifier).syncNow(),
                          ),
                        ),
                      ListTile(
                        leading: const Icon(Icons.download_outlined),
                        title: const Text('Exportar backup (JSON)'),
                        subtitle: const Text('Todos os seus dados, para guardar ou importar depois'),
                        onTap: () async {
                          final json = await ref.read(dataPortabilityProvider).exportJson();
                          final ok = await DataPortability.saveOrShare(
                            fileName: 'obsidian-body-backup-${DateTime.now().toIso8601String().substring(0, 10)}.json',
                            content: json,
                            mime: 'application/json',
                          );
                          if (ok && context.mounted) showSnack(context, 'Backup exportado.');
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.table_chart_outlined),
                        title: const Text('Exportar séries (CSV)'),
                        subtitle: const Text('Planilha com todo o histórico de treinos'),
                        onTap: () async {
                          final csv = await ref.read(dataPortabilityProvider).exportSetsCsv();
                          final ok = await DataPortability.saveOrShare(fileName: 'obsidian-body-series.csv', content: csv, mime: 'text/csv');
                          if (ok && context.mounted) showSnack(context, 'CSV exportado.');
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.upload_outlined),
                        title: const Text('Importar backup (JSON)'),
                        onTap: () async {
                          try {
                            final raw = await DataPortability.pickJson();
                            if (raw == null) return;
                            final n = await ref.read(dataPortabilityProvider).importJson(raw);
                            if (context.mounted) showSnack(context, '$n registros importados.');
                            ref.read(syncControllerProvider.notifier).syncNow();
                          } catch (e) {
                            if (context.mounted) showSnack(context, e is FormatException ? e.message : 'Arquivo inválido.', error: true);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // ------------------------------------------------ Ajuda
                const SectionHeader('Ajuda'),
                ObsidianCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: const Text('Como usar o app'),
                    subtitle: const Text('Um tour rápido de 1 minuto com o Vulkan'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showAppTour(context),
                  ),
                ),
                const SizedBox(height: 20),
                // ------------------------------------------------ Conta
                const SectionHeader('Conta'),
                ObsidianCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      if (user?.isDemo ?? false)
                        const ListTile(
                          leading: Icon(Icons.science_outlined, color: AppColors.sheen),
                          title: Text('Modo Demonstração'),
                          subtitle: Text('Dados de exemplo, sem nuvem. Configure o Supabase para ativar login e sincronização (docs/SETUP.md).'),
                        )
                      else ...[
                        ListTile(
                          leading: const Icon(Icons.logout),
                          title: const Text('Sair'),
                          subtitle: const Text('Remove a sessão salva deste aparelho'),
                          onTap: () async {
                            final ok = await confirmDialog(context, title: 'Sair?', message: 'Seus dados continuam salvos e sincronizados.', confirmLabel: 'Sair');
                            if (ok) await ref.read(authControllerProvider.notifier).signOut();
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.devices_other),
                          title: const Text('Sair de todos os dispositivos'),
                          subtitle: const Text('Revoga as sessões em todos os aparelhos'),
                          onTap: () async {
                            final ok = await confirmDialog(
                              context,
                              title: 'Sair de todos os dispositivos?',
                              message: 'Você precisará entrar novamente em cada aparelho.',
                              confirmLabel: 'Sair de todos',
                            );
                            if (ok) await ref.read(authControllerProvider.notifier).signOut(allDevices: true);
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.delete_forever_outlined, color: AppColors.danger),
                          title: const Text('Excluir conta', style: TextStyle(color: AppColors.danger)),
                          subtitle: const Text('Apaga sua conta e todos os dados na nuvem e neste aparelho (LGPD)'),
                          onTap: () => _deleteAccount(context, ref),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Center(child: Text('Obsidian Body · Forje seu corpo.', style: t.bodySmall)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: 'Excluir conta definitivamente?',
      message: 'Sua conta e TODOS os dados (treinos, medidas, conversas) serão apagados da nuvem e deste aparelho. '
          'Isso não pode ser desfeito. Exporte um backup antes, se quiser.',
      confirmLabel: 'Excluir tudo',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(authRepositoryProvider).deleteAccount();
      final db = ref.read(databaseProvider);
      await db.wipeUserData();
    } on AuthFailure catch (e) {
      if (context.mounted) showSnack(context, e.message, error: true);
    }
  }
}

class _RemindersCard extends ConsumerWidget {
  const _RemindersCard();

  static const _days = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

  Future<void> _apply(AppSettings s) async {
    if (s.remindersEnabled) {
      await NotificationService.instance.scheduleReminders(weekdays: s.reminderDays, hour: s.reminderHour, minute: s.reminderMinute);
    } else {
      await NotificationService.instance.cancelReminders();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appSettingsProvider);
    final n = ref.read(appSettingsProvider.notifier);
    return ObsidianCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_outlined),
            title: const Text('Lembretes de treino'),
            value: s.remindersEnabled,
            onChanged: (v) async {
              if (v) await NotificationService.instance.requestPermission();
              await n.update((x) => x.copyWith(remindersEnabled: v));
              await _apply(ref.read(appSettingsProvider));
            },
          ),
          if (s.remindersEnabled) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var d = 1; d <= 7; d++)
                    FilterChip(
                      label: Text(_days[d - 1]),
                      selected: s.reminderDays.contains(d),
                      onSelected: (v) async {
                        final days = {...s.reminderDays};
                        v ? days.add(d) : days.remove(d);
                        await n.update((x) => x.copyWith(reminderDays: days));
                        await _apply(ref.read(appSettingsProvider));
                      },
                    ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Horário'),
              trailing: Text('${s.reminderHour.toString().padLeft(2, '0')}:${s.reminderMinute.toString().padLeft(2, '0')}'),
              onTap: () async {
                final time = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute));
                if (time == null) return;
                await n.update((x) => x.copyWith(reminderHour: time.hour, reminderMinute: time.minute));
                await _apply(ref.read(appSettingsProvider));
              },
            ),
          ],
        ],
      ),
    );
  }
}
