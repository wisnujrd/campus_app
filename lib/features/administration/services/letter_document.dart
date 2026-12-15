import '../models/letter.dart';

abstract interface class LetterDocumentService {
  String number(LetterRequest request);
}

class DemoLetterDocument implements LetterDocumentService {
  @override
  String number(LetterRequest request) => 'SIM/K1/${request.id}';
}
