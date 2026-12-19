/// Une ligne du coffre : un numéro à recopier (sécurité sociale, dossier MDPH, mutuelle, contrat).
class VaultEntry {
  const VaultEntry({required this.id, required this.label, required this.value, this.ownerId = ''});

  final String id;
  final String label;
  final String value;

  /// Profil à qui appartient la ligne ; vide pour « moi ».
  final String ownerId;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'value': value,
    if (ownerId.isNotEmpty) 'owner': ownerId,
  };

  static VaultEntry? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vLabel = pJson['label'];
    final vValue = pJson['value'];

    return vId is String && vId.isNotEmpty && vLabel is String && vValue is String
        ? VaultEntry(
            id: vId,
            label: vLabel,
            value: vValue,
            ownerId: pJson['owner'] is String ? (pJson['owner']! as String) : '',
          )
        : null;
  }
}

List<VaultEntry> vaultFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (VaultEntry.fromJson(vRaw) case final VaultEntry vEntry) vEntry,
];

List<Object?> vaultToJson(List<VaultEntry> pEntries) => [
  for (final vEntry in pEntries) vEntry.toJson(),
];

/// Cache un numéro : seuls les deux derniers caractères restent visibles.
String maskValue(String pValue) {
  final vText = pValue.trim();
  if (vText.length <= 2) {
    return '•' * vText.length;
  }

  return '${'•' * (vText.length - 2)}${vText.substring(vText.length - 2)}';
}
