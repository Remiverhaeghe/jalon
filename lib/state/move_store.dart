import '../logic/move_checklist.dart';
import 'settings_controller.dart';

/// Les démarches de déménagement cochées, rangées dans les réglages sous la clé `movesDone`.
extension MoveSettings on SettingsController {
  Set<MoveStep> get movesDone => movesDoneFromJson(rawSetting('movesDone'));

  Future<void> toggleMoveStep(MoveStep pStep) =>
      setRawSetting('movesDone', movesDoneToJson(toggleMove(movesDone, pStep)));
}
