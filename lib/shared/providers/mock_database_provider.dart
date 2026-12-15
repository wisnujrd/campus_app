import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/mock_database.dart';

final mockDatabaseProvider = Provider<MockDatabase>((ref) => MockDatabase());
