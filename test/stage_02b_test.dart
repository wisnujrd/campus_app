import 'package:campus_app/features/academic/repositories/academic_repository.dart';
import 'package:campus_app/features/study_plan/models/krs_rules.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('KRS rules and submission', () async {
    final repo = MockAcademicRepository(MockDatabase());
    var data = await repo.load();
    final passed = data.grades.map((g) => g.code).toSet();
    KrsIssue? issue(String code, List<String> chosen) => krsIssue(
          data.offered.firstWhere((c) => c.code == code),
          data.offered.where((c) => chosen.contains(c.code)),
          passed,
          data.maxCredits,
        );
    expect(issue('IF601', []), isNull);
    expect(issue('IF602', ['IF601']), KrsIssue.conflict);
    expect(issue('IF603', []), KrsIssue.prerequisite);
    expect(issue('IF604', []), KrsIssue.full);
    expect(issue('IF607', ['IF601', 'IF605', 'IF606']), KrsIssue.credits);

    await repo.setPlanned('cl-if601', true);
    await repo.submitPlan();
    await repo.setPlanned('cl-if605', true);
    data = await repo.load();
    expect(data.planStatus, 'submitted');
    expect(data.plannedIds, {'cl-if601'});
    expect(data.enrolled.length, 3);
  });
}
