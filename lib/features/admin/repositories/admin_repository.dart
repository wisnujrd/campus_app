import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/entities.dart';
import '../../academic/models/planned_meeting.dart';
import '../../../shared/models/user_role.dart';
import '../../academic/repositories/academic_repository.dart';
import '../../finance/models/payment.dart';
import '../../notifications/models/campus_notice.dart';
import '../../administration/models/letter.dart';
import '../models/admin_models.dart';

abstract interface class AdminRepository {
  List<AdminUser> users();
  List<MasterEntry> master();
  List<Course> courses();
  List<StudyPlan> plans();
  List<Bill> bills();
}

class MockAdminRepository implements AdminRepository {
  MockAdminRepository(this._db, this.actor, this.clock);
  final MockDatabase _db;
  final String actor;
  final DateTime Function() clock;
  void _require() {
    if (_db.userRoles[actor] != UserRole.admin ||
        _db.inactiveProfiles.contains(actor)) {
      throw AdminIssue.access;
    }
  }

  void _log(String action, String entity, [String note = '']) =>
      _db.adminAudit.add((
        actor: actor,
        action: action,
        entity: entity,
        time: clock(),
        note: note,
      ));
  String _id(String kind) => 'demo-$kind-${++_db.adminSequence}';
  List<AuditEntry> audit() {
    _require();
    return _db.adminAudit.reversed.toList();
  }

  List<LetterRequest> letters() {
    _require();
    return _db.letters.reversed.toList();
  }

  List<AdminAnnouncement> announcements() {
    _require();
    return _db.adminAnnouncements.reversed.toList();
  }

  @override
  List<Course> courses() {
    _require();
    return List.unmodifiable(_db.courses);
  }

  @override
  List<MasterEntry> master() {
    _require();
    return List.unmodifiable(_db.masterEntries);
  }

  @override
  List<Bill> bills() {
    _require();
    return List.unmodifiable(_db.bills);
  }

  @override
  List<StudyPlan> plans() {
    _require();
    return _db.studyPlans
        .where((p) => p.status != 'draft')
        .toList()
        .reversed
        .toList();
  }

  List<Payment> transactions(String bill) {
    _require();
    return _db.payments
        .where((p) => p.billId == bill)
        .toList()
        .reversed
        .toList();
  }

  List<StudyPlanItem> items(String plan) {
    _require();
    return _db.studyPlanItems.where((i) => i.studyPlanId == plan).toList();
  }

  List<CourseClass> classes() {
    _require();
    return List.unmodifiable(_db.classes);
  }

  String get activeTerm {
    _require();
    return _db.currentSemesterId;
  }

  Profile _profile(String id) => _db.profiles.singleWhere((p) => p.id == id);
  @override
  List<AdminUser> users() {
    _require();
    AdminUser row(
      String profile,
      String id,
      String identifier,
      String program,
      bool student,
    ) {
      final p = _profile(profile);
      return (
        profile: profile,
        id: id,
        name: p.fullName,
        email: p.email,
        identifier: identifier,
        program: program,
        active: !_db.inactiveProfiles.contains(profile),
        student: student,
      );
    }

    return [
      for (final s in _db.students)
        row(s.profileId, s.id, s.nim, s.studyProgramId, true),
      for (final l in _db.lecturers)
        row(l.profileId, l.id, l.nidn, l.studyProgramId, false),
    ];
  }

  void saveUser({
    String? profile,
    required bool student,
    required String name,
    required String email,
    required String identifier,
    required String program,
    int? year,
  }) {
    _require();
    final normalized = email.trim().toLowerCase();
    final code = identifier.trim();
    if (name.trim().isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalized) ||
        code.isEmpty ||
        !_db.masterEntries.any(
          (e) => e.kind == MasterKind.program && e.id == program,
        )) {
      throw AdminIssue.invalid;
    }
    if (_db.profiles.any(
          (p) => p.id != profile && p.email.toLowerCase() == normalized,
        ) ||
        users().any(
          (u) =>
              u.profile != profile &&
              u.student == student &&
              u.identifier == code,
        )) {
      throw AdminIssue.duplicate;
    }
    final old = profile == null
        ? null
        : users()
              .where((u) => u.profile == profile && u.student == student)
              .firstOrNull;
    if (profile != null && old == null) throw AdminIssue.invalid;
    final pid = profile ?? _id('profile');
    final p = Profile(pid, name.trim(), normalized);
    if (old == null) {
      _db.profiles.add(p);
      _db.userRoles[pid] = student ? UserRole.student : UserRole.lecturer;
      _db.adminCreatedProfiles.add(pid);
    } else {
      _db.profiles[_db.profiles.indexOf(_profile(pid))] = p;
    }
    if (student) {
      final prior = _db.students.where((s) => s.profileId == pid).firstOrNull;
      final next = Student(
        prior?.id ?? _id('student'),
        pid,
        program,
        prior?.advisorId ?? '',
        code,
        year ?? prior?.entryYear ?? clock().year,
      );
      if (prior == null) {
        _db.students.add(next);
        _db.studyPlans.add(
          StudyPlan(_id('plan'), next.id, MockDatabase.krsSemesterId, 'draft'),
        );
      } else {
        _db.students[_db.students.indexOf(prior)] = next;
      }
    } else {
      final prior = _db.lecturers.where((l) => l.profileId == pid).firstOrNull;
      final next = Lecturer(prior?.id ?? _id('lecturer'), pid, program, code);
      if (prior == null) {
        _db.lecturers.add(next);
      } else {
        _db.lecturers[_db.lecturers.indexOf(prior)] = next;
      }
      for (final a in _db.classLecturers.where(
        (a) => a.lecturerId == next.id,
      )) {
        final info = _db.classInfo[a.classId];
        if (info != null) {
          _db.classInfo[a.classId] = (
            capacity: info.capacity,
            reservedSeats: info.reservedSeats,
            isRequired: info.isRequired,
            prerequisite: info.prerequisite,
            lecturer: p.fullName,
          );
        }
      }
    }
    _db.adminCreatedProfiles.add(pid);
    _log(old == null ? 'user.create' : 'user.update', pid);
  }

  void setActive(String profile, bool enabled) {
    _require();
    if (!users().any((u) => u.profile == profile)) throw AdminIssue.invalid;
    if (enabled) {
      _db.inactiveProfiles.remove(profile);
    } else {
      _db.inactiveProfiles.add(profile);
    }
    _log(enabled ? 'user.enable' : 'user.disable', profile);
  }

  void saveMaster(MasterEntry entry) {
    _require();
    final id = entry.id.trim(), name = entry.name.trim();
    if (id.isEmpty || name.isEmpty) throw AdminIssue.invalid;
    final parentKind = switch (entry.kind) {
      MasterKind.program => MasterKind.faculty,
      MasterKind.semester => MasterKind.year,
      MasterKind.curriculum => MasterKind.program,
      _ => null,
    };
    if (parentKind != null &&
        !_db.masterEntries.any(
          (m) => m.kind == parentKind && m.id == entry.parent,
        )) {
      throw AdminIssue.invalid;
    }
    final index = _db.masterEntries.indexWhere(
      (m) => m.kind == entry.kind && m.id == id,
    );
    if (_db.masterEntries.any(
      (m) =>
          m.kind == entry.kind &&
          m.id != id &&
          m.name.toLowerCase() == name.toLowerCase(),
    )) {
      throw AdminIssue.duplicate;
    }
    final record = (kind: entry.kind, id: id, name: name, parent: entry.parent);
    if (index < 0) {
      _db.masterEntries.add(record);
    } else {
      _db.masterEntries[index] = record;
    }
    _log('master.save', id, entry.kind.name);
  }

  Set<String> curriculumCourses(String id) {
    _require();
    return _db.curriculumCourses
        .where((e) => e.curriculum == id)
        .map((e) => e.course)
        .toSet();
  }

  void setCurriculumCourses(String id, Set<String> courses) {
    _require();
    if (!master().any((m) => m.kind == MasterKind.curriculum && m.id == id) ||
        courses.any((course) => !_db.courses.any((c) => c.id == course))) {
      throw AdminIssue.invalid;
    }
    _db.curriculumCourses.removeWhere((e) => e.curriculum == id);
    _db.curriculumCourses.addAll(
      courses.map((c) => (curriculum: id, course: c)),
    );
    _log('curriculum.courses', id);
  }

  void removeMaster(MasterEntry entry) {
    _require();
    if (_db.masterEntries.any((r) => r.parent == entry.id) ||
        _db.students.any((r) => r.studyProgramId == entry.id) ||
        _db.lecturers.any((r) => r.studyProgramId == entry.id) ||
        _db.schedules.any((r) => r.roomCode == entry.id) ||
        _db.classes.any((r) => r.semesterId == entry.id) ||
        _db.studyPlans.any((r) => r.semesterId == entry.id) ||
        _db.bills.any((r) => r.semesterId == entry.id) ||
        [activeTerm, MockDatabase.krsSemesterId].contains(entry.id)) {
      throw AdminIssue.inUse;
    }
    if (entry.kind == MasterKind.curriculum &&
        curriculumCourses(entry.id).isNotEmpty) {
      throw AdminIssue.inUse;
    }
    _db.masterEntries.removeWhere(
      (e) => e.kind == entry.kind && e.id == entry.id,
    );
    _log('master.remove', entry.id);
  }

  void activateSemester(String id) {
    _require();
    if (!master().any((m) => m.kind == MasterKind.semester && m.id == id)) {
      throw AdminIssue.invalid;
    }
    _db.currentSemesterId = id;
    _log('semester.activate', id);
  }

  void saveCourse(String? id, String code, String name, int credits) {
    _require();
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty ||
        name.trim().isEmpty ||
        credits < 1 ||
        credits > 24) {
      throw AdminIssue.invalid;
    }
    final prior = id == null
        ? null
        : _db.courses.where((c) => c.id == id).firstOrNull;
    if (id != null && prior == null) throw AdminIssue.invalid;
    if (_db.courses.any((c) => c.id != id && c.code == cleanCode)) {
      throw AdminIssue.duplicate;
    }
    if (prior != null &&
        prior.code != cleanCode &&
        _db.classInfo.values.any((c) => c.prerequisite == prior.code)) {
      throw AdminIssue.inUse;
    }
    if (prior != null &&
        prior.credits != credits &&
        _db.classes.any(
          (c) => c.courseId == id && _db.roster(c.id).isNotEmpty,
        )) {
      throw AdminIssue.inUse;
    }
    final next = Course(id ?? _id('course'), cleanCode, name.trim(), credits);
    if (prior == null) {
      _db.courses.add(next);
    } else {
      _db.courses[_db.courses.indexOf(prior)] = next;
    }
    _log('course.save', next.id);
  }

  void removeCourse(String id) {
    _require();
    final course = _db.courses.where((c) => c.id == id).firstOrNull;
    if (course == null) throw AdminIssue.invalid;
    if (_db.curriculumCourses.any((e) => e.course == id) ||
        _db.classes.any((c) => c.courseId == id) ||
        _db.classInfo.values.any((c) => c.prerequisite == course.code)) {
      throw AdminIssue.inUse;
    }
    _db.courses.remove(course);
    _log('course.remove', id);
  }

  AdminClassInput? classInput(String id) {
    _require();
    final c = _db.classes.where((c) => c.id == id).firstOrNull;
    if (c == null) return null;
    final schedule = _db.schedules.where((s) => s.classId == id).firstOrNull;
    final info = _db.classInfo[id];
    return (
      id: id,
      course: c.courseId,
      semester: c.semesterId,
      section: c.classCode,
      lecturer:
          _db.classLecturers
              .where((a) => a.classId == id)
              .firstOrNull
              ?.lecturerId ??
          '',
      room: schedule?.roomCode ?? '',
      day: schedule?.dayOfWeek ?? 1,
      start: schedule?.startTime ?? '08:00',
      end: schedule?.endTime ?? '09:00',
      capacity: info?.capacity ?? 30,
      required: info?.isRequired ?? true,
      prerequisite: info?.prerequisite,
    );
  }

  String saveClass(AdminClassInput input, {bool planned = false}) {
    _require();
    final course = _db.courses.where((c) => c.id == input.course).firstOrNull;
    final lecturer = _db.lecturers
        .where((l) => l.id == input.lecturer)
        .firstOrNull;
    final old = _db.classes.where((c) => c.id == input.id).firstOrNull;
    if (_db.plannedMeetings.any((m) => m.classId == input.id)) {
      throw AdminIssue.inUse;
    }
    final time = RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$');
    if (course == null ||
        (!planned && lecturer == null) ||
        (lecturer != null &&
            _db.inactiveProfiles.contains(lecturer.profileId)) ||
        !master().any(
          (m) => m.kind == MasterKind.semester && m.id == input.semester,
        ) ||
        !(master().any(
              (m) => m.kind == MasterKind.room && m.id == input.room,
            ) ||
            _db.schedules.any((s) => s.roomCode == input.room)) ||
        input.section.trim().isEmpty ||
        input.day < 1 ||
        input.day > (planned ? 7 : 5) ||
        input.capacity < 1 ||
        !time.hasMatch(input.start) ||
        !time.hasMatch(input.end) ||
        input.start.compareTo(input.end) >= 0 ||
        (input.prerequisite != null &&
            (input.prerequisite == course.code ||
                !_db.courses.any((c) => c.code == input.prerequisite)))) {
      throw AdminIssue.invalid;
    }
    if (old != null &&
        (old.courseId != input.course || old.semesterId != input.semester) &&
        _db.studyPlanItems.any((i) => i.classId == old.id)) {
      throw AdminIssue.inUse;
    }
    if (_db.classes.any(
      (c) =>
          c.id != input.id &&
          c.courseId == input.course &&
          c.semesterId == input.semester &&
          c.classCode == input.section.trim(),
    )) {
      throw AdminIssue.duplicate;
    }
    if (input.capacity <
        _db.roster(input.id).length +
            (_db.classInfo[input.id]?.reservedSeats ?? 0)) {
      throw AdminIssue.inUse;
    }
    for (final s in _db.schedules) {
      if (s.classId == input.id ||
          s.dayOfWeek != input.day ||
          !_db.classes.any(
            (c) => c.id == s.classId && c.semesterId == input.semester,
          )) {
        continue;
      }
      if (input.start.compareTo(s.endTime) < 0 &&
          s.startTime.compareTo(input.end) < 0 &&
          (s.roomCode == input.room ||
              _db.classLecturers.any(
                (x) => x.classId == s.classId && x.lecturerId == lecturer?.id,
              ))) {
        throw AdminIssue.duplicate;
      }
    }
    final id = old?.id ?? _id('class');
    final next = CourseClass(
      id,
      input.course,
      input.semester,
      input.section.trim(),
    );
    if (old == null) {
      _db.classes.add(next);
    } else {
      _db.classes[_db.classes.indexOf(old)] = next;
    }
    _db.schedules.removeWhere((s) => s.classId == id);
    _db.schedules.add(
      ClassSchedule(
        'schedule-$id',
        id,
        input.room,
        input.day,
        input.start,
        input.end,
      ),
    );
    _db.classLecturers.removeWhere((a) => a.classId == id);
    if (lecturer != null) {
      _db.classLecturers.add((classId: id, lecturerId: lecturer.id));
    }
    _db.classInfo[id] = (
      capacity: input.capacity,
      reservedSeats: _db.classInfo[id]?.reservedSeats ?? 0,
      isRequired: input.required,
      prerequisite: input.prerequisite,
      lecturer: lecturer == null ? '' : _profile(lecturer.profileId).fullName,
    );
    _log('class.save', id);
    return id;
  }

  bool hasMeetingPlan(String id) =>
      _db.plannedMeetings.any((m) => m.classId == id);

  void savePlannedClass(
    AdminClassInput input,
    List<DateTime> dates,
    List<Map<String, dynamic>> agendas,
  ) {
    _require();
    if (dates.isEmpty || dates.length > 52 || dates.length != agendas.length) {
      throw AdminIssue.invalid;
    }
    final id = saveClass(input, planned: true);
    final course = _db.courses.firstWhere((c) => c.id == input.course);
    for (var i = 0; i < dates.length; i++) {
      _db.plannedMeetings.add(
        PlannedMeeting(
          id: '$id:${i + 1}',
          classId: id,
          course: course.name,
          section: input.section,
          number: i + 1,
          date: dates[i],
          start: input.start,
          end: input.end,
          room: input.room,
          topic: agendas[i]['topic'] as String? ?? '',
          description: agendas[i]['description'] as String? ?? '',
        ),
      );
    }
  }

  void removeClass(String id) {
    _require();
    if (hasMeetingPlan(id) ||
        _db.studyPlanItems.any((i) => i.classId == id) ||
        _db.learningItems.any((i) => i.classId == id) ||
        _db.attendanceSessions.any((s) => s.meeting.classId == id) ||
        _db.gradeComponents.any((g) => g.classId == id)) {
      throw AdminIssue.inUse;
    }
    _db.classes.removeWhere((c) => c.id == id);
    _db.schedules.removeWhere((s) => s.classId == id);
    _db.classLecturers.removeWhere((a) => a.classId == id);
    _db.classInfo.remove(id);
    _log('class.remove', id);
  }

  void decide(String id, String status, String note) {
    _require();
    final p = _db.studyPlans.where((p) => p.id == id).firstOrNull;
    if (p == null ||
        p.status != 'submitted' ||
        !['approved', 'rejected', 'revision_required'].contains(status)) {
      throw AdminIssue.transition;
    }
    if (status != 'approved' && note.trim().isEmpty) throw AdminIssue.invalid;
    final student = _db.students.singleWhere((s) => s.id == p.studentId);
    if (status == 'approved') {
      if (p.semesterId != MockDatabase.krsSemesterId) throw AdminIssue.invalid;
      try {
        MockAcademicRepository(_db, student.profileId).validateCurrentPlan();
      } on StateError {
        throw AdminIssue.invalid;
      } on ArgumentError {
        throw AdminIssue.invalid;
      }
      for (final item in items(id)) {
        if (!_db.enrollments.any((e) => e.studyPlanItemId == item.id)) {
          _db.enrollments.add(ClassEnrollment(_id('enrollment'), item.id));
        }
      }
    }
    _db.studyPlans[_db.studyPlans.indexOf(p)] = StudyPlan(
      p.id,
      p.studentId,
      p.semesterId,
      status,
    );
    _log('krs.$status', p.id, note.trim());
    _db.notify(
      student.profileId,
      NoticeKind.academic,
      NoticeEvent.planDecision,
      p.id,
      '/study-plan',
      status,
      clock(),
      version: '${_db.adminAudit.length}',
    );
  }

  void saveBill({
    String? id,
    required String student,
    required String term,
    required int amount,
    required DateTime due,
  }) {
    _require();
    if (amount <= 0 ||
        !_db.students.any((s) => s.id == student) ||
        !master().any((m) => m.kind == MasterKind.semester && m.id == term)) {
      throw AdminIssue.invalid;
    }
    final old = id == null
        ? null
        : _db.bills.where((b) => b.id == id).firstOrNull;
    if (id != null && old == null) throw AdminIssue.invalid;
    if (_db.bills.any(
      (b) => b.id != id && b.studentId == student && b.semesterId == term,
    )) {
      throw AdminIssue.duplicate;
    }
    if (old != null &&
        (old.status == 'paid' || transactions(old.id).isNotEmpty) &&
        (old.totalAmount != amount ||
            old.studentId != student ||
            old.semesterId != term)) {
      throw AdminIssue.inUse;
    }
    final next = Bill(
      id ?? _id('bill'),
      student,
      term,
      amount,
      due,
      old?.status ?? 'unpaid',
    );
    if (old == null) {
      _db.bills.add(next);
    } else {
      _db.bills[_db.bills.indexOf(old)] = next;
    }
    _log('bill.save', next.id);
  }

  void announce(String title, String body, UserRole target) {
    _require();
    if (title.trim().isEmpty || body.trim().isEmpty) throw AdminIssue.invalid;
    final id = _id('announcement'), now = clock();
    _db.adminAnnouncements.add((
      id: id,
      title: title.trim(),
      body: body.trim(),
      target: target.name,
      time: now,
    ));
    for (final pair in _db.userRoles.entries.where(
      (p) => p.value == target && !_db.inactiveProfiles.contains(p.key),
    )) {
      _db.notify(
        pair.key,
        NoticeKind.academic,
        NoticeEvent.adminAnnouncement,
        id,
        '/notifications',
        '${title.trim()}\n${body.trim()}',
        now,
      );
    }
    _log('announcement.publish', id, target.name);
  }

  void withdrawAnnouncement(String id) {
    _require();
    if (!_db.adminAnnouncements.any((item) => item.id == id)) {
      throw AdminIssue.invalid;
    }
    _db.adminAnnouncements.removeWhere((item) => item.id == id);
    _log('announcement.withdraw', id);
  }

  List<({int meeting, DateTime start, bool active, int present})>
  attendanceHistory(String classId) {
    _require();
    final now = clock();
    return [
      for (final session in _db.attendanceSessions.reversed.where(
        (s) => s.meeting.classId == classId,
      ))
        (
          meeting: session.meeting.number,
          start: session.start,
          active: session.active(now),
          present: _db.attendanceRecords
              .where((r) => r.sessionId == session.id)
              .length,
        ),
    ];
  }

  ({
    int enrolled,
    int present,
    int sessions,
    int published,
    int activities,
    List<String> students,
  })
  monitor(String id) {
    _require();
    final roster = _db.roster(id);
    final enrollmentIds = roster.map((e) => e.id).toSet();
    final sessions = _db.attendanceSessions
        .where((s) => s.meeting.classId == id)
        .map((s) => s.id)
        .toSet();
    return (
      enrolled: roster.length,
      present: _db.attendanceRecords
          .where((r) => sessions.contains(r.sessionId))
          .length,
      sessions: sessions.length,
      published: _db.finalGrades
          .where((g) => enrollmentIds.contains(g.enrollmentId))
          .length,
      activities: _db.learningItems
          .where((i) => i.classId == id && i.published)
          .length,
      students: [
        for (final e in roster)
          if (_db.enrollmentProfile(e.id) case final profile?)
            _profile(profile).fullName,
      ],
    );
  }
}
