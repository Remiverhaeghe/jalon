import 'package:flutter/material.dart';

import '../logic/statement_bank.dart';
import 'bank_badge.dart';

/// Titre d'une partie de l'écran d'un dossier, précédé de la pastille d'une banque pour un groupe de relevés.
class FolderHeading extends StatelessWidget {
  const FolderHeading(this.text, {super.key, this.bank});

  final String text;

  /// Banque dont la pastille précède le titre d'un groupe de relevés.
  final StatementBank? bank;

  @override
  Widget build(BuildContext pContext) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Row(
      children: [
        if (bank case final StatementBank vBank) ...[
          BankBadge(bank: vBank),
          const SizedBox(width: 10),
        ],
        Expanded(child: Text(text, style: Theme.of(pContext).textTheme.titleMedium)),
      ],
    ),
  );
}
