/// Lecture d'un courriel enregistré (.eml) : l'objet, l'expéditeur, la date, le texte et les pièces
/// jointes. Rien n'est envoyé nulle part : le fichier est lu sur le téléphone.
library;

import 'dart:convert';
import 'dart:typed_data';

class EmlAttachment {
  const EmlAttachment({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

class EmlMessage {
  const EmlMessage({
    this.subject = '',
    this.from = '',
    this.date = '',
    this.body = '',
    this.attachments = const [],
  });

  final String subject;
  final String from;
  final String date;

  /// Le texte du message (la version texte, à défaut la version web dépouillée de ses balises).
  final String body;
  final List<EmlAttachment> attachments;

  /// Le texte à ranger comme papier : objet, expéditeur, date, puis le message.
  String get asText => [
    if (subject.isNotEmpty) subject,
    if (from.isNotEmpty) from,
    if (date.isNotEmpty) date,
    '',
    body,
  ].join('\n').trim();
}

/// Vrai quand [pBytes] ressemble à un courriel enregistré : des en-têtes usuels au tout début.
bool looksLikeEml(Uint8List pBytes) {
  final vHead = latin1.decode(pBytes.take(2048).toList(), allowInvalid: true).toLowerCase();

  return !vHead.contains('%pdf') &&
      RegExp(
            r'^(mime-version|from|received|return-path|date|subject|message-id|to):',
            multiLine: true,
          ).allMatches(vHead).length >=
          2;
}

typedef _Headers = Map<String, String>;

({_Headers headers, String body}) _split(String pRaw) {
  final vText = pRaw.replaceAll('\r\n', '\n');
  final vAt = vText.indexOf('\n\n');
  final vHead = vAt < 0 ? vText : vText.substring(0, vAt);
  final vBody = vAt < 0 ? '' : vText.substring(vAt + 2);
  final rHeaders = <String, String>{};
  String? vKey;
  for (final vLine in vHead.split('\n')) {
    if ((vLine.startsWith(' ') || vLine.startsWith('\t')) && vKey != null) {
      rHeaders[vKey] = '${rHeaders[vKey]} ${vLine.trim()}';
      continue;
    }
    final vColon = vLine.indexOf(':');
    if (vColon > 0) {
      vKey = vLine.substring(0, vColon).trim().toLowerCase();
      rHeaders[vKey] = vLine.substring(vColon + 1).trim();
    }
  }

  return (headers: rHeaders, body: vBody);
}

String? _param(String pHeader, String pName) {
  final vQuoted = RegExp('$pName\\s*=\\s*"([^"]*)"', caseSensitive: false).firstMatch(pHeader);
  if (vQuoted != null) {
    return vQuoted.group(1);
  }

  return RegExp('$pName\\s*=\\s*([^;\\s]+)', caseSensitive: false).firstMatch(pHeader)?.group(1);
}

String _decodeText(List<int> pBytes, String? pCharset) {
  final vCharset = (pCharset ?? 'utf-8').toLowerCase();
  if (vCharset.contains('8859') || vCharset.contains('1252') || vCharset.contains('latin')) {
    return latin1.decode(pBytes, allowInvalid: true);
  }

  return utf8.decode(pBytes, allowMalformed: true);
}

Uint8List _quotedPrintable(String pText) {
  final vOut = <int>[];
  final vSoft = pText.replaceAll(RegExp(r'=\n'), '');
  final vBytes = latin1.encode(vSoft);
  for (var vAt = 0; vAt < vBytes.length; vAt++) {
    if (vBytes[vAt] == 0x3D && vAt + 2 < vBytes.length) {
      final vHex = int.tryParse(String.fromCharCodes(vBytes.sublist(vAt + 1, vAt + 3)), radix: 16);
      if (vHex != null) {
        vOut.add(vHex);
        vAt += 2;
        continue;
      }
    }
    vOut.add(vBytes[vAt]);
  }

  return Uint8List.fromList(vOut);
}

Uint8List _body(String pBody, String? pEncoding) {
  switch ((pEncoding ?? '').toLowerCase()) {
    case 'base64':
      try {
        return base64.decode(pBody.replaceAll(RegExp(r'\s'), ''));
      } on FormatException {
        return Uint8List(0);
      }
    case 'quoted-printable':
      return _quotedPrintable(pBody);
    default:
      return Uint8List.fromList(latin1.encode(pBody));
  }
}

/// Les mots encodés d'un en-tête (« =?utf-8?B?…?= », « =?iso-8859-1?Q?…?= »).
String decodeMimeWords(String pText) =>
    pText.replaceAllMapped(RegExp(r'=\?([^?]+)\?([bBqQ])\?([^?]*)\?='), (pMatch) {
      final vData = pMatch.group(3)!;
      final vBytes = pMatch.group(2)!.toLowerCase() == 'b'
          ? base64.decode(base64.normalize(vData))
          : _quotedPrintable(vData.replaceAll('_', ' '));

      return _decodeText(vBytes, pMatch.group(1));
    });

String _htmlToText(String pHtml) {
  var vText = pHtml
      .replaceAll(RegExp(r'<(style|script)[^>]*>.*?</\1>', caseSensitive: false, dotAll: true), '')
      .replaceAll(RegExp(r'<(br|/p|/div|/tr|/li|/h\d)[^>]*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '');
  const vEntities = {
    '&nbsp;': ' ',
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&#39;': "'",
  };
  vEntities.forEach((pKey, pValue) => vText = vText.replaceAll(pKey, pValue));

  return vText
      .split('\n')
      .map((pLine) => pLine.trim())
      .where((pLine) => pLine.isNotEmpty)
      .join('\n');
}

void _walk(String pRaw, StringBuffer pPlain, StringBuffer pHtml, List<EmlAttachment> pFiles) {
  final vPart = _split(pRaw);
  final vType = vPart.headers['content-type'] ?? 'text/plain';
  final vTypeName = vType.split(';').first.trim().toLowerCase();
  if (vTypeName.startsWith('multipart/')) {
    final vBoundary = _param(vType, 'boundary');
    if (vBoundary == null) {
      return;
    }
    final vParts = vPart.body.split('--$vBoundary');
    for (final vOne in vParts.skip(1)) {
      if (vOne.startsWith('--')) {
        break;
      }
      _walk(vOne.startsWith('\n') ? vOne.substring(1) : vOne, pPlain, pHtml, pFiles);
    }

    return;
  }
  final vBytes = _body(vPart.body, vPart.headers['content-transfer-encoding']);
  final vDisposition = vPart.headers['content-disposition'] ?? '';
  final vName = _param(vDisposition, 'filename') ?? _param(vType, 'name');
  if (vName != null || vDisposition.toLowerCase().startsWith('attachment')) {
    if (vBytes.isNotEmpty) {
      pFiles.add(EmlAttachment(name: decodeMimeWords(vName ?? 'piece'), bytes: vBytes));
    }

    return;
  }
  final vText = _decodeText(vBytes, _param(vType, 'charset'));
  if (vTypeName == 'text/html') {
    pHtml.write(vText);
  } else if (vTypeName == 'text/plain') {
    pPlain.write(vText);
  }
}

/// Le courriel que dit [pBytes] ; ses pièces jointes sont rendues telles quelles.
EmlMessage parseEml(Uint8List pBytes) {
  final vRaw = latin1.decode(pBytes, allowInvalid: true);
  final vTop = _split(vRaw);
  final vPlain = StringBuffer();
  final vHtml = StringBuffer();
  final vFiles = <EmlAttachment>[];
  _walk(vRaw, vPlain, vHtml, vFiles);
  final vText = vPlain.toString().trim().isNotEmpty
      ? vPlain.toString().trim()
      : _htmlToText(vHtml.toString());

  return EmlMessage(
    subject: decodeMimeWords(vTop.headers['subject'] ?? ''),
    from: decodeMimeWords(vTop.headers['from'] ?? ''),
    date: vTop.headers['date'] ?? '',
    body: vText,
    attachments: vFiles,
  );
}
