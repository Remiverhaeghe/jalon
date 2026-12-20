/// Contrôle de l'acompte noté : l'estimation (loyers imposables de l'an dernier × taux) peut
/// s'éloigner de ce que le prélèvement à la source prend réellement. Un écart de plus de 20 % mérite
/// d'être regardé sur impots.gouv.fr (modulation de l'acompte).
library;

enum InstallmentCheck { unknown, ok, tooLow, tooHigh }

/// Écart toléré, en pourcent de l'estimation.
const installmentTolerancePercent = 20;

/// Compare l'acompte mensuel noté [pNotedCents] à l'estimation [pEstimateCents] ; [unknown] sans
/// estimation, [tooLow] quand rien n'est noté ou que l'acompte est sous la tolérance, [tooHigh]
/// au-dessus.
InstallmentCheck checkInstallment(int pNotedCents, int pEstimateCents) {
  if (pEstimateCents <= 0) {
    return InstallmentCheck.unknown;
  }
  final vGap = (pNotedCents - pEstimateCents) * 100 / pEstimateCents;
  if (vGap < -installmentTolerancePercent) {
    return InstallmentCheck.tooLow;
  }
  if (vGap > installmentTolerancePercent) {
    return InstallmentCheck.tooHigh;
  }

  return InstallmentCheck.ok;
}
