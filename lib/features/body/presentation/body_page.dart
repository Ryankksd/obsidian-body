import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/charts.dart';
import '../../vulkan/presentation/vulkan_avatar.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../data/db/app_database.dart';
import '../data/body_repository.dart';

class BodyPage extends StatelessWidget {
  const BodyPage({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Padding(
          padding: Responsive.pagePadding(context).copyWith(bottom: 0),
          child: PageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHeader(title: 'Corpo', subtitle: 'Medidas e fotos de progresso'),
                const TabBar(
                  tabAlignment: TabAlignment.start,
                  isScrollable: true,
                  indicatorColor: AppColors.lava,
                  labelColor: AppColors.ember,
                  tabs: [Tab(text: 'Medidas'), Tab(text: 'Fotos')],
                ),
                const SizedBox(height: 12),
                const Expanded(child: TabBarView(children: [_MeasurementsTab(), _PhotosTab()])),
              ],
            ),
          ),
        ),
      );
}

class _MeasurementsTab extends ConsumerStatefulWidget {
  const _MeasurementsTab();

  @override
  ConsumerState<_MeasurementsTab> createState() => _MeasurementsTabState();
}

class _MeasurementsTabState extends ConsumerState<_MeasurementsTab> {
  String _field = 'weight';

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(measurementsProvider);
    final t = Theme.of(context).textTheme;
    return data.when(
      loading: () => const LoadingState(),
      error: (e, _) => const ErrorState(),
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.straighten,
            art: const VulkanAvatar(size: 120),
            title: 'Anote seu peso',
            message: 'Comece só com o peso de hoje. Se quiser, adicione cintura, braço e outras medidas. '
                'Anotando de vez em quando, você vê aqui um gráfico da sua mudança.',
            actionLabel: 'Anotar meu peso',
            onAction: () => showMeasurementDialog(context),
          );
        }
        final points = [
          for (final m in list)
            if (measurementValue(m, _field) != null) (m.date.toLocal(), measurementValue(m, _field)!),
        ];
        final latest = list.last;
        final first = list.first;
        String delta(String f) {
          final a = measurementValue(first, f);
          final b = measurementValue(latest, f);
          if (a == null || b == null) return '';
          final d = b - a;
          return '${d >= 0 ? '+' : ''}${Fmt.number(d, maxDecimals: 1)}';
        }

        return ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            ResponsiveGrid(
              columns: Responsive.columns(context, mobile: 2, tablet: 4, desktop: 4),
              children: [
                for (final f in ['weight', 'bodyFat', 'waist', 'arm'])
                  StatTile(
                    label: kMeasurementFields[f]!.$1,
                    value: measurementValue(latest, f) == null ? '—' : '${Fmt.number(measurementValue(latest, f)!, maxDecimals: 1)} ${kMeasurementFields[f]!.$2}',
                    caption: delta(f).isEmpty ? null : '${delta(f)} desde o início',
                    accent: f == _field,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            ObsidianCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('EVOLUÇÃO', style: t.labelSmall)),
                      DropdownButton<String>(
                        value: _field,
                        underline: const SizedBox(),
                        items: [for (final e in kMeasurementFields.entries) DropdownMenuItem(value: e.key, child: Text(e.value.$1))],
                        onChanged: (v) => setState(() => _field = v ?? _field),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LavaLineChart(points: points, unit: kMeasurementFields[_field]!.$2, color: _field == 'weight' ? AppColors.sheen : AppColors.lava),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Text('REGISTROS', style: t.labelSmall)),
                FilledButton.icon(onPressed: () => showMeasurementDialog(context), icon: const Icon(Icons.add), label: const Text('Registrar')),
              ],
            ),
            const SizedBox(height: 10),
            for (final m in list.reversed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ObsidianCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  onTap: () => showMeasurementDialog(context, existing: m),
                  child: Row(
                    children: [
                      SizedBox(width: 90, child: Text(Fmt.short(m.date), style: t.titleSmall)),
                      Expanded(
                        child: Text(
                          [
                            for (final e in kMeasurementFields.entries)
                              if (measurementValue(m, e.key) != null) '${e.value.$1} ${Fmt.number(measurementValue(m, e.key)!, maxDecimals: 1)}${e.value.$2}',
                          ].join(' · '),
                          style: t.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => ref.read(bodyRepositoryProvider).deleteMeasurement(m.id),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

Future<void> showMeasurementDialog(BuildContext context, {BodyMeasurement? existing}) => showDialog<void>(
      context: context,
      builder: (_) => _MeasurementDialog(existing: existing),
    );

class _MeasurementDialog extends ConsumerStatefulWidget {
  const _MeasurementDialog({this.existing});
  final BodyMeasurement? existing;

  @override
  ConsumerState<_MeasurementDialog> createState() => _MeasurementDialogState();
}

class _MeasurementDialogState extends ConsumerState<_MeasurementDialog> {
  late DateTime _date = widget.existing?.date.toLocal() ?? DateTime.now();
  late final Map<String, TextEditingController> _c = {
    for (final f in kMeasurementFields.keys)
      f: TextEditingController(
        text: widget.existing == null || measurementValue(widget.existing!, f) == null
            ? ''
            : Fmt.number(measurementValue(widget.existing!, f)!, maxDecimals: 1),
      ),
  };

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.existing == null ? 'Registrar medidas' : 'Editar medidas'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(Fmt.full(_date)),
                  onTap: () async {
                    final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2015), lastDate: DateTime.now());
                    if (d != null) setState(() => _date = d);
                  },
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final e in kMeasurementFields.entries)
                      SizedBox(
                        width: 186,
                        child: TextField(
                          controller: _c[e.key],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(labelText: e.value.$1, suffixText: e.value.$2),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () async {
              final values = {for (final e in _c.entries) e.key: Fmt.parseDecimal(e.value.text)};
              if (values.values.every((v) => v == null)) {
                Navigator.pop(context);
                return;
              }
              await ref.read(bodyRepositoryProvider).saveMeasurement(id: widget.existing?.id, date: _date, values: values);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Salvar'),
          ),
        ],
      );
}

class _PhotosTab extends ConsumerStatefulWidget {
  const _PhotosTab();

  @override
  ConsumerState<_PhotosTab> createState() => _PhotosTabState();
}

class _PhotosTabState extends ConsumerState<_PhotosTab> {
  final _selected = <String>[];

  Future<void> _add(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 2000, imageQuality: 88);
      if (file == null) return;
      await ref.read(bodyRepositoryProvider).addPhoto(sourcePath: file.path, date: DateTime.now());
    } catch (e) {
      if (mounted) showSnack(context, 'Não foi possível adicionar a foto.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(photosProvider);
    final t = Theme.of(context).textTheme;
    final canCamera = Platform.isAndroid;
    return photos.when(
      loading: () => const LoadingState(),
      error: (e, _) => const ErrorState(),
      data: (list) {
        final actions = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (canCamera)
              FilledButton.icon(onPressed: () => _add(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined), label: const Text('Câmera')),
            OutlinedButton.icon(onPressed: () => _add(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: const Text('Escolher foto')),
            if (_selected.length == 2)
              FilledButton.icon(
                onPressed: () {
                  final a = list.firstWhere((p) => p.id == _selected[0]);
                  final b = list.firstWhere((p) => p.id == _selected[1]);
                  final ordered = a.date.isBefore(b.date) ? [a, b] : [b, a];
                  showDialog<void>(context: context, builder: (_) => _CompareDialog(before: ordered[0], after: ordered[1]));
                },
                icon: const Icon(Icons.compare),
                label: const Text('Comparar'),
              ),
          ],
        );
        if (list.isEmpty) {
          return Column(
            children: [
              const Expanded(
                child: EmptyState(
                  icon: Icons.photo_outlined,
                  title: 'Nenhuma foto',
                  message: 'As fotos ficam só neste aparelho, em pasta privada do app. Nada vai para a nuvem.',
                ),
              ),
              actions,
              const SizedBox(height: 24),
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Row(
              children: [
                const Icon(Icons.lock_outline, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(child: Text('Privadas: armazenadas só neste aparelho. Selecione 2 para comparar.', style: t.bodySmall)),
              ],
            ),
            const SizedBox(height: 12),
            actions,
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: Responsive.columns(context, mobile: 3, tablet: 4, desktop: 6),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.75,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final p = list[i];
                final sel = _selected.contains(p.id);
                return GestureDetector(
                  onTap: () => setState(() {
                    if (sel) {
                      _selected.remove(p.id);
                    } else {
                      if (_selected.length == 2) _selected.removeAt(0);
                      _selected.add(p.id);
                    }
                  }),
                  onLongPress: () async {
                    final ok = await confirmDialog(context, title: 'Apagar foto?', message: 'Ela será removida deste aparelho.', confirmLabel: 'Apagar', destructive: true);
                    if (ok) await ref.read(bodyRepositoryProvider).deletePhoto(p);
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(File(p.path), fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.obsidian2, child: Icon(Icons.broken_image_outlined))),
                      ),
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Pill(Fmt.short(p.date), color: Colors.white),
                      ),
                      if (sel)
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.lava, width: 3),
                          ),
                          alignment: Alignment.topRight,
                          padding: const EdgeInsets.all(6),
                          child: const Icon(Icons.check_circle, color: AppColors.lava),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _CompareDialog extends StatelessWidget {
  const _CompareDialog({required this.before, required this.after});
  final ProgressPhoto before;
  final ProgressPhoto after;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final days = after.date.difference(before.date).inDays;
    Widget side(ProgressPhoto p, String label) => Expanded(
          child: Column(
            children: [
              Text(label, style: t.labelSmall),
              Text(Fmt.short(p.date), style: t.titleSmall),
              const SizedBox(height: 8),
              Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(p.path), fit: BoxFit.contain))),
            ],
          ),
        );
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: SizedBox(
        width: 900,
        height: 640,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text('$days dias de forja', style: t.headlineSmall),
              const SizedBox(height: 12),
              Expanded(child: Row(children: [side(before, 'ANTES'), const SizedBox(width: 12), side(after, 'DEPOIS')])),
              const SizedBox(height: 8),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar')),
            ],
          ),
        ),
      ),
    );
  }
}
