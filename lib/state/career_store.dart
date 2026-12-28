import '../logic/career_reader.dart';
import 'settings_controller.dart';

/// Le dernier relevé de carrière lu, rangé dans les réglages du téléphone sous la clé
/// `retirementCareer` (trimestres et points seulement).
extension CareerSettings on SettingsController {
  CareerStatement? get careerStatement {
    final vRaw = rawSetting('retirementCareer');
    if (vRaw is! Map<String, Object?>) {
      return null;
    }
    int? number(String pKey) => vRaw[pKey] is int ? vRaw[pKey]! as int : null;

    return (
      required: number('required'),
      recorded: number('recorded'),
      pointsCenti: number('points'),
    );
  }

  Future<void> setCareerStatement(CareerStatement? pStatement) => setRawSetting(
    'retirementCareer',
    pStatement == null
        ? null
        : {
            if (pStatement.required != null) 'required': pStatement.required,
            if (pStatement.recorded != null) 'recorded': pStatement.recorded,
            if (pStatement.pointsCenti != null) 'points': pStatement.pointsCenti,
          },
  );
}
