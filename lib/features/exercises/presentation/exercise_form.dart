import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/labels.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../data/db/app_database.dart';
import '../data/exercise_repository.dart';

/// Formulário para criar/editar exercício próprio. Retorna o id salvo.
Future<String?> showExerciseForm(BuildContext context, {Exercise? existing}) => showDialog<String>(
      context: context,
      builder: (_) => _ExerciseFormDialog(existing: existing),
    );

class _ExerciseFormDialog extends ConsumerStatefulWidget {
  const _ExerciseFormDialog({this.existing});
  final Exercise? existing;

  @override
  ConsumerState<_ExerciseFormDialog> createState() => _ExerciseFormDialogState();
}

class _ExerciseFormDialogState extends ConsumerState<_ExerciseFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _instructions = TextEditingController(text: widget.existing?.instructions);
  late String _muscle = widget.existing?.muscle ?? 'chest';
  late String _equipment = widget.existing?.equipment ?? 'barbell';
  late final Set<String> _secondary = Labels.splitMuscles(widget.existing?.secondaryMuscles ?? '').toSet();

  @override
  void dispose() {
    _name.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(exerciseRepositoryProvider);
    final secondary = (_secondary..remove(_muscle)).join(',');
    String id;
    if (widget.existing == null) {
      id = await repo.createCustom(
        name: _name.text,
        muscle: _muscle,
        equipment: _equipment,
        secondary: secondary,
        instructions: _instructions.text,
      );
    } else {
      id = widget.existing!.id;
      await repo.updateCustom(
        id,
        ExercisesCompanion(
          name: Value(_name.text.trim()),
          muscle: Value(_muscle),
          equipment: Value(_equipment),
          secondaryMuscles: Value(secondary),
          instructions: Value(_instructions.text.trim()),
        ),
      );
    }
    if (mounted) {
      Navigator.pop(context, id);
      showSnack(context, widget.existing == null ? 'Exercício criado.' : 'Exercício atualizado.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Novo exercício' : 'Editar exercício'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Nome'),
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Informe o nome' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _muscle,
                  decoration: const InputDecoration(labelText: 'Grupo muscular principal'),
                  items: [for (final m in Labels.muscles.entries) DropdownMenuItem(value: m.key, child: Text(m.value))],
                  onChanged: (v) => setState(() => _muscle = v ?? _muscle),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _equipment,
                  decoration: const InputDecoration(labelText: 'Equipamento'),
                  items: [for (final m in Labels.equipment.entries) DropdownMenuItem(value: m.key, child: Text(m.value))],
                  onChanged: (v) => setState(() => _equipment = v ?? _equipment),
                ),
                const SizedBox(height: 14),
                Text('Músculos secundários', style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final m in Labels.muscles.entries.where((e) => e.key != _muscle))
                      FilterChip(
                        label: Text(m.value),
                        selected: _secondary.contains(m.key),
                        onSelected: (v) => setState(() => v ? _secondary.add(m.key) : _secondary.remove(m.key)),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _instructions,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Instruções (opcional)', alignLabelWithHint: true),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _save, child: const Text('Salvar')),
      ],
    );
  }
}
