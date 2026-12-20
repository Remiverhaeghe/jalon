import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pdf_failure.dart';

void main() {
  test('un mot de passe demandé, une erreur de type ou le reste se distinguent', () {
    expect(
      classifyPdfError(Exception('Cannot open an encrypted document. The password is required')),
      PdfFailure.protectedByPassword,
    );
    expect(classifyPdfError(ArgumentError('Password is wrong')), PdfFailure.protectedByPassword);
    expect(classifyPdfError(_typeError()), PdfFailure.unknownStructure);
    expect(classifyPdfError(StateError('autre')), PdfFailure.unreadable);
  });
}

Object _typeError() {
  try {
    final dynamic vValue = 'texte';
    vValue as int;
  } on TypeError catch (pError) {
    return pError;
  }

  return Object();
}
