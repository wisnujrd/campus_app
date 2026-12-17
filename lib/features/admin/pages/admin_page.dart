import 'meeting_preview.dart';
import '../../classes/pages/assignment_list.dart';
import '../../classes/repositories/assignment_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/models/entities.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../administration/models/letter.dart';
import '../../notifications/providers/campus_services.dart';
import '../models/admin_models.dart';
import '../providers/admin_provider.dart';
import '../repositories/admin_repository.dart';

class AdminPage extends ConsumerStatefulWidget {
  const AdminPage({super.key, this.section = 'dashboard', this.reference});
  final String section;
  final String? reference;
  @override
  ConsumerState<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends ConsumerState<AdminPage> {
  String _query = '';
  String _filter = '';
  String _master = 'program';
  String? _selected;
  AppLocalizations get l => AppLocalizations.of(context);
  DateFormat get date => DateFormat.yMMMd(l.localeName);
  void _notice(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  bool _apply(void Function() action) {
    try {
      action();
      setState(() {});
      _notice(l.learnDone);
      return true;
    } on AdminIssue {
      _notice(l.adminError);
      return false;
    }
  }

  bool _matches(String value) => value.toLowerCase().contains(_query);

  Future<void> _confirm(void Function() action, {String? label}) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label ?? l.adminConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
          ),
        ],
      ),
    );
    if (yes == true && mounted) _apply(action);
  }

  Future<void> _form(
    String title,
    List<({String label, String value, Map<String, String>? options})> fields,
    void Function(List<String>) save,
  ) async {
    final values = fields.map((f) => f.value).toList();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < fields.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: switch (fields[i].options) {
                      final options? => DropdownButtonFormField<String>(
                        initialValue: options.containsKey(values[i])
                            ? values[i]
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: fields[i].label),
                        items: [
                          for (final p in options.entries)
                            DropdownMenuItem(
                              value: p.key,
                              child: Text(
                                p.value,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => values[i] = v ?? '',
                      ),
                      null => TextFormField(
                        initialValue: values[i],
                        decoration: InputDecoration(labelText: fields[i].label),
                        onChanged: (v) => values[i] = v,
                      ),
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (_apply(() => save(values))) Navigator.pop(ctx);
              },
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }

  ({String label, String value, Map<String, String>? options}) _field(
    String label, [
    String value = '',
    Map<String, String>? options,
  ]) => (label: label, value: value, options: options);

  Widget _search({Map<String, String>? filters}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        decoration: InputDecoration(
          labelText: l.adminFilter,
          prefixIcon: const Icon(Icons.search),
        ),
      ),
      if (filters != null)
        DropdownButton<String>(
          value: filters.containsKey(_filter) ? _filter : '',
          isExpanded: true,
          items: [
            for (final item in filters.entries)
              DropdownMenuItem(value: item.key, child: Text(item.value)),
          ],
          onChanged: (v) => setState(() => _filter = v ?? ''),
        ),
    ],
  );

  Widget _row(
    String title,
    String body, {
    VoidCallback? tap,
    Widget? trailing,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: AppCard(
      onTap: tap,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: Text(body),
        trailing: trailing,
      ),
    ),
  );
  Widget _button(String label, VoidCallback action) => Align(
    alignment: Alignment.centerLeft,
    child: FilledButton(onPressed: action, child: Text(label)),
  );

  Map<String, String> _masterOptions(
    MockAdminRepository repo,
    MasterKind kind,
  ) => {
    for (final e in repo.master().where((e) => e.kind == kind)) e.id: e.name,
  };
  String _masterLabel(MasterKind kind) => switch (kind) {
    MasterKind.faculty => l.adminFaculty,
    MasterKind.program => l.profileProgram,
    MasterKind.year => l.adminYear,
    MasterKind.semester => l.profileTerm,
    MasterKind.room => l.room,
    MasterKind.curriculum => l.adminCurriculum,
  };

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(adminRepositoryProvider);
    if (repo == null) {
      if (!ref.watch(campusServicesDemo)) return const NotConnectedView();
      return Center(child: Text(l.unauthorized));
    }
    final title = switch (widget.section) {
      'users' => l.adminUsers,
      'master' => l.adminMaster,
      'plans' => l.studyPlan,
      'billing' => l.finance,
      'monitor' => l.adminMonitor,
      'announcements' => l.adminAnnouncements,
      _ => l.dashboard,
    };
    final children = switch (widget.section) {
      'users' => _users(repo),
      'master' => _masters(repo),
      'plans' => _plans(repo),
      'billing' => _billing(repo),
      'monitor' => _monitor(repo),
      'announcements' => _announcements(repo),
      _ => _dashboard(repo),
    };
    return CampusPage(title: title, subtitle: l.admin, children: children);
  }

  List<Widget> _dashboard(MockAdminRepository repo) {
    final users = repo.users();
    final pending = repo.plans().where((p) => p.status == 'submitted').length;
    final bills = repo.bills();
    final paid = bills
        .where((b) => b.status == 'paid')
        .fold(0, (sum, b) => sum + b.totalAmount);
    final letters = repo
        .letters()
        .where(
          (r) => [
            LetterStatus.submitted,
            LetterStatus.review,
            LetterStatus.approved,
          ].contains(r.status),
        )
        .length;
    final stats = [
      (l.student, '${users.where((u) => u.student).length}', '/admin/users'),
      (l.lecturer, '${users.where((u) => !u.student).length}', '/admin/users'),
      (l.adminCourse, '${repo.courses().length}', '/admin/master'),
      (
        l.classes,
        '${repo.classes().where((c) => c.semesterId == repo.activeTerm).length}',
        '/admin/monitor',
      ),
      (l.adminActiveSemester, repo.activeTerm, '/admin/master'),
      (l.studyPlan, '$pending · ${l.letterReview}', '/admin/plans'),
      (
        l.finance,
        '${bills.where((b) => b.status != 'paid').length} · ${l.payUnpaid}',
        '/admin/billing',
      ),
      (l.adminPaidSummary, _money(paid), '/admin/billing'),
      (l.administration, '$letters · ${l.letterReview}', '/administration'),
      (
        l.notifications,
        '${ref.watch(unreadNoticesProvider)} · ${l.noticeUnread}',
        '/notifications',
      ),
      (
        l.adminAnnouncements,
        '${repo.announcements().length}',
        '/admin/announcements',
      ),
    ];
    return [
      CardGrid(
        children: [
          for (final (label, value, path) in stats)
            _row(label, value, tap: () => context.go(path)),
        ],
      ),
      SectionTitle(l.adminActivity),
      if (repo.audit().isEmpty) Text(l.learnEmpty),
      for (final entry in repo.audit().take(10))
        _row(
          entry.entity,
          '${entry.action} · ${date.add_Hm().format(entry.time)}\n${entry.note}',
        ),
    ];
  }

  String _money(int value) => NumberFormat.currency(
    locale: l.localeName,
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(value);

  List<Widget> _users(MockAdminRepository repo) {
    final programs = _masterOptions(repo, MasterKind.program);
    Future<void> edit(bool student, [AdminUser? user]) => _form(
      student ? l.student : l.lecturer,
      [
        _field(l.adminName, user?.name ?? ''),
        _field(l.email, user?.email ?? ''),
        _field(student ? 'NIM' : 'NIDN', user?.identifier ?? ''),
        _field(l.profileProgram, user?.program ?? '', programs),
        if (student) _field(l.profileCohort),
      ],
      (v) => repo.saveUser(
        profile: user?.profile,
        student: student,
        name: v[0],
        email: v[1],
        identifier: v[2],
        program: v[3],
        year: student && v[4].isNotEmpty
            ? (int.tryParse(v[4]) ?? (throw AdminIssue.invalid))
            : null,
      ),
    );
    final rows = repo
        .users()
        .where(
          (u) =>
              _matches('${u.name} ${u.identifier} ${u.email} ${u.program}') &&
              switch (_filter) {
                'student' => u.student,
                'lecturer' => !u.student,
                'inactive' => !u.active,
                _ => true,
              },
        )
        .toList();
    return [
      _search(
        filters: {
          '': l.noticeAll,
          'student': l.student,
          'lecturer': l.lecturer,
          'inactive': l.adminInactive,
        },
      ),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton(
            onPressed: () => edit(true),
            child: Text('${l.learnAdd} ${l.student}'),
          ),
          OutlinedButton(
            onPressed: () => edit(false),
            child: Text('${l.learnAdd} ${l.lecturer}'),
          ),
        ],
      ),
      if (rows.isEmpty) Text(l.learnEmpty),
      if (rows.isNotEmpty && MediaQuery.sizeOf(context).width >= 1024)
        AppCard(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [
                DataColumn(label: Text(l.adminName)),
                DataColumn(label: Text(l.adminId)),
                DataColumn(label: Text(l.email)),
                DataColumn(label: Text(l.profileProgram)),
                DataColumn(label: Text(l.adminStatus)),
              ],
              rows: [
                for (final u in rows)
                  DataRow(
                    cells: [
                      DataCell(Text(u.name), onTap: () => edit(u.student, u)),
                      DataCell(Text(u.identifier)),
                      DataCell(Text(u.email)),
                      DataCell(Text(programs[u.program] ?? u.program)),
                      DataCell(
                        Text(u.active ? l.active : l.adminInactive),
                        onTap: () => _confirm(
                          () => repo.setActive(u.profile, !u.active),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        )
      else
        for (final u in rows)
          _row(
            u.name,
            '${u.identifier} · ${u.email}\n${programs[u.program] ?? u.program} · ${u.active ? l.active : l.adminInactive}',
            tap: () => edit(u.student, u),
            trailing: IconButton(
              icon: Icon(
                u.active ? Icons.person_off_outlined : Icons.person_add_alt_1,
              ),
              tooltip: u.active ? l.adminDisable : l.adminEnable,
              onPressed: () =>
                  _confirm(() => repo.setActive(u.profile, !u.active)),
            ),
          ),
    ];
  }

  List<Widget> _masters(MockAdminRepository repo) {
    final kinds = {
      for (final m in MasterKind.values) m.name: _masterLabel(m),
      'course': l.adminCourse,
      'class': l.classes,
    };
    return [
      DropdownButton<String>(
        value: _master,
        isExpanded: true,
        items: [
          for (final item in kinds.entries)
            DropdownMenuItem(value: item.key, child: Text(item.value)),
        ],
        onChanged: (v) => setState(() => _master = v ?? 'program'),
      ),
      _search(),
      if (_master == 'course')
        ..._courses(repo)
      else if (_master == 'class')
        ..._classes(repo)
      else
        ..._catalog(repo, MasterKind.values.byName(_master)),
    ];
  }

  List<Widget> _catalog(MockAdminRepository repo, MasterKind kind) {
    final parent = switch (kind) {
      MasterKind.program => MasterKind.faculty,
      MasterKind.semester => MasterKind.year,
      MasterKind.curriculum => MasterKind.program,
      _ => null,
    };
    Future<void> editCourses(MasterEntry item) async {
      final selected = repo.curriculumCourses(item.id);
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, refresh) => AlertDialog(
            scrollable: true,
            title: Text(item.name),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final course in repo.courses())
                    CheckboxListTile(
                      value: selected.contains(course.id),
                      title: Text(course.name),
                      subtitle: Text(course.code),
                      onChanged: (checked) => refresh(() {
                        if (checked == true) {
                          selected.add(course.id);
                        } else {
                          selected.remove(course.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () {
                  if (_apply(
                    () => repo.setCurriculumCourses(item.id, selected),
                  )) {
                    Navigator.pop(ctx);
                  }
                },
                child: Text(l.save),
              ),
            ],
          ),
        ),
      );
    }

    Future<void> edit([MasterEntry? item]) => _form(
      _masterLabel(kind),
      [
        if (item == null) _field(l.adminId),
        _field(l.adminName, item?.name ?? ''),
        if (parent != null)
          _field(
            l.adminParent,
            item?.parent ?? '',
            _masterOptions(repo, parent),
          ),
      ],
      (v) {
        final offset = item == null ? 1 : 0;
        repo.saveMaster((
          kind: kind,
          id: item?.id ?? v.first,
          name: v[offset],
          parent: parent == null ? null : v[offset + 1],
        ));
      },
    );
    final list = repo
        .master()
        .where((m) => m.kind == kind && _matches('${m.id} ${m.name}'))
        .toList();
    return [
      _button(l.learnAdd, () => edit()),
      if (list.isEmpty) Text(l.learnEmpty),
      for (final m in list)
        _row(
          m.name,
          '${m.id}${m.parent == null ? '' : ' · ${m.parent}'}',
          tap: () => edit(m),
          trailing: PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'courses') {
                editCourses(m);
              } else if (v == 'active') {
                _confirm(
                  () => repo.activateSemester(m.id),
                  label: l.adminActiveSemester,
                );
              } else {
                _confirm(() => repo.removeMaster(m), label: l.learnDelete);
              }
            },
            itemBuilder: (_) => [
              if (kind == MasterKind.curriculum)
                PopupMenuItem(value: 'courses', child: Text(l.adminCourse)),
              if (kind == MasterKind.semester && repo.activeTerm != m.id)
                PopupMenuItem(value: 'active', child: Text(l.adminEnable)),
              PopupMenuItem(value: 'remove', child: Text(l.learnDelete)),
            ],
          ),
        ),
    ];
  }

  List<Widget> _courses(MockAdminRepository repo) {
    Future<void> edit([Course? item]) => _form(
      l.adminCourse,
      [
        _field(l.adminId, item?.code ?? ''),
        _field(l.adminName, item?.name ?? ''),
        _field(l.credits, item?.credits.toString() ?? ''),
      ],
      (v) => repo.saveCourse(item?.id, v[0], v[1], int.tryParse(v[2]) ?? 0),
    );
    final list = repo
        .courses()
        .where((m) => _matches('${m.code} ${m.name}'))
        .toList();
    return [
      _button(l.learnAdd, () => edit()),
      if (list.isEmpty) Text(l.learnEmpty),
      for (final c in list)
        _row(
          c.name,
          '${c.code} · ${c.credits} ${l.credits}',
          tap: () => edit(c),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l.learnDelete,
            onPressed: () =>
                _confirm(() => repo.removeCourse(c.id), label: l.learnDelete),
          ),
        ),
    ];
  }

  List<Widget> _classes(MockAdminRepository repo) {
    final courses = {
      for (final c in repo.courses()) c.id: '${c.code} · ${c.name}',
    };
    final lecturers = {
      for (final u in repo.users().where((u) => !u.student && u.active))
        u.id: u.name,
    };
    final terms = _masterOptions(repo, MasterKind.semester);
    final rooms = {
      ..._masterOptions(repo, MasterKind.room),
      for (final c in repo.classes())
        if (repo.classInput(c.id)!.room.isNotEmpty)
          repo.classInput(c.id)!.room: repo.classInput(c.id)!.room,
    };
    Future<void> edit([AdminClassInput? item]) => _form(
      l.classes,
      [
        _field(l.adminCourse, item?.course ?? '', courses),
        _field(l.profileTerm, item?.semester ?? repo.activeTerm, terms),
        _field(l.adminSection, item?.section ?? ''),
        _field(l.lecturer, item?.lecturer ?? '', lecturers),
        _field(l.room, item?.room ?? '', rooms),
        _field(l.adminDay, item?.day.toString() ?? '1'),
        _field(l.adminStart, item?.start ?? '08:00'),
        _field(l.adminEnd, item?.end ?? '09:40'),
        _field(l.adminCapacity, item?.capacity.toString() ?? '30'),
        _field(l.adminPrereq, item?.prerequisite ?? '', {
          '': l.noticeAll,
          for (final c in repo.courses()) c.code: '${c.code} · ${c.name}',
        }),
        _field(l.mandatory, item?.required == false ? 'no' : 'yes', {
          'yes': l.mandatory,
          'no': l.elective,
        }),
      ],
      (v) => repo.saveClass((
        id: item?.id ?? '',
        course: v[0],
        semester: v[1],
        section: v[2],
        lecturer: v[3],
        room: v[4],
        day: int.tryParse(v[5]) ?? 0,
        start: v[6],
        end: v[7],
        capacity: int.tryParse(v[8]) ?? 0,
        prerequisite: v[9].isEmpty ? null : v[9],
        required: v[10] == 'yes',
      )),
    );
    Future<void> plan() async {
      List<String>? input;
      await _form(
        l.meetingPreview,
        [
          _field(l.adminCourse, '', courses),
          _field(l.profileTerm, repo.activeTerm, terms),
          _field(l.adminSection, ''),
          _field(l.room, '', rooms),
          _field(l.academicField('starts_on'), ''),
          _field(l.adminDay, '1'),
          _field(l.adminStart, '08:00'),
          _field(l.adminEnd, '09:40'),
          _field(l.adminCapacity, '30'),
          _field(l.meetingCount, '16'),
        ],
        (values) {
          final start = DateTime.tryParse(values[4]);
          final day = int.tryParse(values[5]) ?? 0;
          final count = int.tryParse(values[9]) ?? 0;
          if (start == null || day < 1 || day > 7 || count < 1 || count > 52) {
            throw AdminIssue.invalid;
          }
          input = List.of(values);
        },
      );
      final v = input;
      if (!mounted || v == null) return;
      final dates = weeklyMeetings(
        DateTime.parse(v[4]),
        int.parse(v[5]),
        int.parse(v[9]),
      );
      final agendas = await previewMeetings(
        context,
        dates,
        '${v[6]} - ${v[7]}',
      );
      if (!mounted || agendas == null) return;
      _apply(
        () => repo.savePlannedClass(
          (
            id: '',
            course: v[0],
            semester: v[1],
            section: v[2],
            lecturer: '',
            room: v[3],
            day: int.parse(v[5]),
            start: v[6],
            end: v[7],
            capacity: int.tryParse(v[8]) ?? 0,
            prerequisite: null,
            required: true,
          ),
          dates,
          agendas,
        ),
      );
    }

    Future<void> assign(String id) async {
      final selected = await showDialog<String>(
        context: context,
        builder: (dialog) => SimpleDialog(
          title: Text(l.assignmentTitle),
          children: [
            for (final entry in lecturers.entries)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialog, entry.key),
                child: Text(entry.value),
              ),
          ],
        ),
      );
      if (!mounted || selected == null) return;
      try {
        await ref
            .read(assignmentRepositoryProvider)
            .change('propose', id, teacher: selected);
        if (mounted) ref.invalidate(assignmentsProvider);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l.adminError)));
        }
      }
    }

    final list = repo
        .classes()
        .where(
          (c) =>
              _matches('${courses[c.courseId]} ${c.classCode} ${c.semesterId}'),
        )
        .toList();
    return [
      _button(l.learnAdd, plan),
      const AssignmentList(admin: true),
      if (list.isEmpty) Text(l.learnEmpty),
      for (final c in list)
        _row(
          '${courses[c.courseId] ?? c.courseId} · ${c.classCode}',
          '${c.semesterId} · ${repo.classInput(c.id)!.room} · ${repo.classInput(c.id)!.start}–${repo.classInput(c.id)!.end}',
          tap: repo.hasMeetingPlan(c.id)
              ? () => assign(c.id)
              : () => edit(repo.classInput(c.id)),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l.learnDelete,
            onPressed: () =>
                _confirm(() => repo.removeClass(c.id), label: l.learnDelete),
          ),
        ),
    ];
  }

  String _planStatus(String status) => switch (status) {
    'submitted' => l.submitted,
    'approved' => l.approved,
    'rejected' => l.rejected,
    'revision_required' => l.revision,
    _ => l.draft,
  };
  List<Widget> _plans(MockAdminRepository repo) {
    final students = {
      for (final u in repo.users().where((u) => u.student)) u.id: u,
    };
    final classes = {for (final c in repo.classes()) c.id: c};
    final courses = {for (final c in repo.courses()) c.id: c};
    final list = repo
        .plans()
        .where(
          (p) =>
              _matches(
                '${students[p.studentId]?.name} ${students[p.studentId]?.identifier} ${students[p.studentId]?.program} ${p.semesterId}',
              ) &&
              (_filter.isEmpty || p.status == _filter),
        )
        .toList();
    final selected = repo
        .plans()
        .where((p) => p.id == (_selected ?? widget.reference))
        .firstOrNull;
    return [
      _search(
        filters: {
          '': l.noticeAll,
          'submitted': l.submitted,
          'approved': l.approved,
          'revision_required': l.revision,
          'rejected': l.rejected,
        },
      ),
      if (list.isEmpty) Text(l.learnEmpty),
      for (final plan in list)
        _row(
          students[plan.studentId]?.name ?? plan.studentId,
          '${plan.semesterId} · ${_planStatus(plan.status)}',
          tap: () => setState(() => _selected = plan.id),
        ),
      if (selected != null) ...[
        SectionTitle(
          '${selected.id} · ${students[selected.studentId]?.name ?? ''}',
        ),
        for (final item in repo.items(selected.id))
          _row(
            courses[classes[item.classId]?.courseId]?.name ?? item.classId,
            '${courses[classes[item.classId]?.courseId]?.credits ?? 0} ${l.credits}',
          ),
        Text(
          '${l.credits} · ${repo.items(selected.id).fold(0, (sum, i) => sum + (courses[classes[i.classId]?.courseId]?.credits ?? 0))}',
        ),
        Text(l.adminValidation),
        if (selected.status == 'submitted')
          Wrap(
            spacing: 8,
            children: [
              for (final state in ['approved', 'revision_required', 'rejected'])
                OutlinedButton(
                  onPressed: () => _form(
                    _planStatus(state),
                    [_field(l.letterNote)],
                    (v) => repo.decide(selected.id, state, v.first),
                  ),
                  child: Text(_planStatus(state)),
                ),
            ],
          ),
        for (final entry in repo.audit().where((e) => e.entity == selected.id))
          _row(
            entry.action,
            '${date.add_Hm().format(entry.time)} · ${entry.note}',
          ),
      ],
    ];
  }

  List<Widget> _billing(MockAdminRepository repo) {
    final students = {
      for (final u in repo.users().where((u) => u.student)) u.id: u.name,
    };
    final terms = _masterOptions(repo, MasterKind.semester);
    Future<void> edit([Bill? bill]) => _form(
      l.finance,
      [
        _field(l.student, bill?.studentId ?? '', students),
        _field(l.profileTerm, bill?.semesterId ?? repo.activeTerm, terms),
        _field(l.adminAmount, bill?.totalAmount.toString() ?? ''),
        _field(
          '${l.payDue} (YYYY-MM-DD)',
          (bill?.dueDate ?? repo.clock().add(const Duration(days: 14)))
              .toIso8601String()
              .split('T')
              .first,
        ),
      ],
      (v) {
        final due = DateTime.tryParse(v[3]);
        if (due == null) throw AdminIssue.invalid;
        repo.saveBill(
          id: bill?.id,
          student: v[0],
          term: v[1],
          amount: int.tryParse(v[2]) ?? 0,
          due: due,
        );
      },
    );
    final list = repo
        .bills()
        .where(
          (b) =>
              _matches('${students[b.studentId]} ${b.id} ${b.semesterId}') &&
              (_filter.isEmpty || b.status == _filter),
        )
        .toList();
    final selected = repo.bills().where((b) => b.id == _selected).firstOrNull;
    return [
      _search(
        filters: {'': l.noticeAll, 'paid': l.payPaid, 'unpaid': l.payUnpaid},
      ),
      _button(l.learnAdd, () => edit()),
      if (list.isEmpty) Text(l.learnEmpty),
      for (final bill in list)
        _row(
          students[bill.studentId] ?? bill.studentId,
          '${bill.semesterId} · ${_money(bill.totalAmount)} · ${bill.status == 'paid' ? l.payPaid : l.payUnpaid}',
          tap: () => setState(() => _selected = bill.id),
        ),
      if (selected != null) ...[
        SectionTitle('${selected.id} · ${date.format(selected.dueDate)}'),
        _button(l.learnEdit, () => edit(selected)),
        SectionTitle(l.payHistory),
        if (repo.transactions(selected.id).isEmpty) Text(l.payNoHistory),
        for (final txn in repo.transactions(selected.id))
          _row(
            txn.id,
            '${_money(txn.amount)} · ${txn.status.name} · ${txn.method.name.toUpperCase()} · ${date.add_Hm().format(txn.created)}',
          ),
      ],
    ];
  }

  List<Widget> _monitor(MockAdminRepository repo) {
    final courses = {for (final c in repo.courses()) c.id: c.name};
    final list = repo
        .classes()
        .where(
          (c) =>
              _matches('${courses[c.courseId]} ${c.semesterId}') &&
              c.semesterId == repo.activeTerm,
        )
        .toList();
    final selected = list.where((c) => c.id == _selected).firstOrNull;
    final report = selected == null ? null : repo.monitor(selected.id);
    return [
      _search(),
      if (list.isEmpty) Text(l.noClass),
      for (final c in list)
        _row(
          '${courses[c.courseId] ?? c.courseId} · ${c.classCode}',
          c.semesterId,
          tap: () => setState(() => _selected = c.id),
        ),
      if (report != null) ...[
        SectionTitle(courses[selected!.courseId] ?? selected.id),
        _row(l.adminEnrollment, '${report.enrolled}'),
        _row(
          l.attendance,
          '${report.sessions} · ${l.adminRecords} ${report.present}',
        ),
        _row(
          l.grades,
          '${l.learnPublish} · ${report.published}/${report.enrolled}',
        ),
        _row(l.elearning, '${report.activities}'),
        for (final name in report.students) Text(name),
        for (final session in repo.attendanceHistory(selected.id))
          _row(
            '${l.attMeeting} ${session.meeting}',
            '${date.add_Hm().format(session.start)} · ${session.active ? l.active : l.attEnded} · ${l.attPresent} ${session.present}',
          ),
      ],
    ];
  }

  List<Widget> _announcements(MockAdminRepository repo) => [
    _button(
      l.learnPublish,
      () => _form(
        l.adminAnnouncements,
        [
          _field(l.learnTitle),
          _field(l.learnBody),
          _field(l.adminTarget, 'student', {
            'student': l.student,
            'lecturer': l.lecturer,
            'admin': l.admin,
          }),
        ],
        (v) => repo.announce(v[0], v[1], UserRole.values.byName(v[2])),
      ),
    ),
    if (repo.announcements().isEmpty) Text(l.learnEmpty),
    for (final item in repo.announcements())
      _row(
        item.title,
        '${item.body}\n${item.target} · ${date.add_Hm().format(item.time)}',
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: l.learnDelete,
          onPressed: () => _confirm(
            () => repo.withdrawAnnouncement(item.id),
            label: l.learnDelete,
          ),
        ),
      ),
  ];
}
