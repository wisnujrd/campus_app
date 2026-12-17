import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/repositories/supabase_academic_repository.dart';
import '../repositories/supabase_academic_admin_repository.dart';

const _fields = <String, List<String>>{
  'faculties': ['code', 'name'],
  'study_programs': ['faculty_id', 'code', 'name'],
  'academic_years': ['label', 'starts_on', 'ends_on'],
  'semesters': ['academic_year_id', 'code', 'starts_on', 'ends_on', 'active'],
  'rooms': ['code', 'name'],
  'courses': ['code', 'name', 'credits'],
  'curricula': ['program_id', 'name'],
  'course_classes': [
    'course_id',
    'semester_id',
    'section',
    'capacity',
    'required',
  ],
  'class_schedules': ['class_id', 'room_id', 'weekday', 'starts_at', 'ends_at'],
};
const _relations = <String, List<(String, String)>>{
  'class_lecturers': [
    ('class_id', 'course_classes'),
    ('lecturer_id', 'lecturers'),
  ],
  'curriculum_courses': [
    ('curriculum_id', 'curricula'),
    ('course_id', 'courses'),
  ],
  'course_prerequisites': [
    ('course_id', 'courses'),
    ('prerequisite_id', 'courses'),
  ],
};
const _references = <String, String>{
  'faculty_id': 'faculties',
  'program_id': 'study_programs',
  'academic_year_id': 'academic_years',
  'course_id': 'courses',
  'semester_id': 'semesters',
  'class_id': 'course_classes',
  'room_id': 'rooms',
  'lecturer_id': 'lecturers',
  'curriculum_id': 'curricula',
  'prerequisite_id': 'courses',
};

class BackendMasterPage extends ConsumerStatefulWidget {
  const BackendMasterPage({super.key});
  @override
  ConsumerState<BackendMasterPage> createState() => _BackendMasterPageState();
}

class _BackendMasterPageState extends ConsumerState<BackendMasterPage> {
  String _entity = 'faculties';
  bool _busy = false;

  String _label(AcademicRow row) =>
      (row['name'] ??
              row['label'] ??
              row['code'] ??
              row['section'] ??
              row['nidn'] ??
              row['id'] ??
              '')
          .toString();

  Future<void> _mutate(String entity, Future<void> Function() command) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await command();
      if (mounted) {
        ref.invalidate(academicAdminRowsProvider(entity));
        ref.invalidate(academicAdminOverviewProvider);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).adminError)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(String entity, [AcademicRow? row]) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(academicAdminRepositoryProvider);
    final keys =
        _fields[entity] ??
        _relations[entity]!.map((entry) => entry.$1).toList();
    Map<String, List<AcademicRow>> options;
    try {
      options = Map.fromEntries(
        await Future.wait([
          for (final key in keys)
            if (_references[key] case final table?)
              ref
                  .read(academicAdminRowsProvider(table).future)
                  .then((rows) => MapEntry(key, rows)),
        ]),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.adminError)));
      }
      return;
    }
    if (!mounted) return;
    final values = <String, dynamic>{
      for (final key in keys)
        key:
            row?[key] ??
            (key == 'active'
                ? false
                : key == 'required'
                ? true
                : null),
    };
    final form = GlobalKey<FormState>();
    final save = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(row == null ? l.add : l.accountEdit),
        content: SizedBox(
          width: 440,
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final key in keys)
                  if (options[key] case final entries?)
                    DropdownButtonFormField<String>(
                      initialValue: values[key] as String?,
                      decoration: InputDecoration(
                        labelText: l.academicField(key),
                      ),
                      isExpanded: true,
                      items: [
                        for (final entry in entries)
                          DropdownMenuItem(
                            value: entry['id'] as String,
                            child: Text(_label(entry)),
                          ),
                      ],
                      validator: (value) => value == null ? l.adminError : null,
                      onChanged: (value) => values[key] = value,
                    )
                  else if (key == 'active' || key == 'required')
                    DropdownButtonFormField<bool>(
                      initialValue: values[key] as bool,
                      decoration: InputDecoration(
                        labelText: l.academicField(key),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: true,
                          child: Text(l.accountEnabled),
                        ),
                        DropdownMenuItem(
                          value: false,
                          child: Text(l.accountDisabled),
                        ),
                      ],
                      onChanged: (value) => values[key] = value,
                    )
                  else
                    TextFormField(
                      initialValue: values[key]?.toString(),
                      decoration: InputDecoration(
                        labelText: l.academicField(key),
                        hintText: key.endsWith('_on')
                            ? 'YYYY-MM-DD'
                            : key.endsWith('_at')
                            ? 'HH:mm'
                            : null,
                      ),
                      onChanged: (value) => values[key] = value.trim(),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l.adminError
                          : null,
                    ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(dialog, true);
            },
            child: Text(l.accountSave),
          ),
        ],
      ),
    );
    if (save != true || !mounted) return;
    final relation = _relations[entity];
    await _mutate(entity, () {
      if (relation != null) {
        return repo.link(
          entity,
          true,
          values[relation[0].$1] as String,
          values[relation[1].$1] as String,
        );
      }
      return repo.write(
        entity,
        row == null ? 'create' : 'edit',
        row?['id'] as String?,
        values,
      );
    });
  }

  Future<void> _delete(String entity, AcademicRow row) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(academicAdminRepositoryProvider);
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.adminConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.remove),
          ),
        ],
      ),
    );
    if (!mounted || yes != true) return;
    final relation = _relations[entity];
    await _mutate(
      entity,
      () => relation == null
          ? repo.write(entity, 'delete', row['id'] as String, {})
          : repo.link(
              entity,
              false,
              row[relation[0].$1] as String,
              row[relation[1].$1] as String,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final entity = _entity;
    final refData = <String, Map<Object?, String>>{};
    for (final key
        in _fields[entity] ?? _relations[entity]!.map((entry) => entry.$1)) {
      if (_references[key] case final table?) {
        refData[key] = {
          for (final row
              in ref.watch(academicAdminRowsProvider(table)).asData?.value ??
                  <AcademicRow>[])
            row['id']: _label(row),
        };
      }
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        SectionTitle(l.adminMaster),
        DropdownButtonFormField<String>(
          initialValue: entity,
          items: [
            for (final table in [..._fields.keys, ..._relations.keys])
              DropdownMenuItem(
                value: table,
                child: Text(l.academicField(table)),
              ),
          ],
          onChanged: _busy ? null : (value) => setState(() => _entity = value!),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _busy ? null : () => _edit(entity),
            icon: const Icon(Icons.add),
            label: Text(l.add),
          ),
        ),
        ...ref
            .watch(academicAdminRowsProvider(entity))
            .when(
              loading: () => [const LoadingView()],
              error: (_, __) => [
                MessageView(
                  icon: Icons.error_outline,
                  message: l.adminError,
                  action: TextButton(
                    onPressed: () =>
                        ref.invalidate(academicAdminRowsProvider(entity)),
                    child: Text(l.accountRefresh),
                  ),
                ),
              ],
              data: (rows) => [
                if (rows.isEmpty) Text(l.noAcademicRecords),
                for (final row in rows)
                  AppCard(
                    child: ListTile(
                      title: Text(
                        _fields.containsKey(entity) &&
                                entity != 'class_schedules'
                            ? _label(row)
                            : (refData.values.firstOrNull?[row[refData
                                      .keys
                                      .firstOrNull]] ??
                                  l.academicField(entity)),
                      ),
                      subtitle: Text(
                        ((_fields[entity] ??
                                    _relations[entity]!
                                        .map((v) => v.$1)
                                        .toList())
                                .where((key) => row[key] != null)
                                .map(
                                  (key) =>
                                      '${l.academicField(key)} · ${refData[key]?[row[key]] ?? row[key]}',
                                ))
                            .join('\n'),
                      ),
                      onTap: _busy || _relations.containsKey(entity)
                          ? null
                          : () => _edit(entity, row),
                      trailing: IconButton(
                        onPressed: _busy ? null : () => _delete(entity, row),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: l.remove,
                      ),
                    ),
                  ),
              ],
            ),
      ],
    );
  }
}
