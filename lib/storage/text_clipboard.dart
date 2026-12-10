import 'package:flutter/services.dart';

/// Presse-papiers de texte ; remplacé par une version en mémoire dans les tests.
abstract interface class TextClipboard {
  Future<String?> read();

  Future<void> write(String pText);
}

/// Presse-papiers du téléphone.
class SystemClipboard implements TextClipboard {
  const SystemClipboard();

  @override
  Future<String?> read() async => (await Clipboard.getData(Clipboard.kTextPlain))?.text;

  @override
  Future<void> write(String pText) => Clipboard.setData(ClipboardData(text: pText));
}

/// Presse-papiers en mémoire, pour les tests.
class MemoryClipboard implements TextClipboard {
  MemoryClipboard([this.text]);

  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String pText) async => text = pText;
}
