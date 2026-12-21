import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// LuyMate colours, drawn from modern Khmer textiles: deep indigo silk, saffron gold, lotus pink.
abstract final class LuyPalette {
  static const indigo = Color(0xFF2B2F77);
  static const indigoDeep = Color(0xFF14142B);
  static const indigoMist = Color(0xFFB9BCFF);
  static const saffron = Color(0xFFF2A93B);
  static const saffronSoft = Color(0xFFF5B95A);
  static const lotus = Color(0xFFD9467A);
  static const lotusSoft = Color(0xFFFF9EC0);
  static const jade = Color(0xFF1E7F5C);
  static const jadeSoft = Color(0xFF5DD39E);
  static const amber = Color(0xFF9A6514);
  static const amberSoft = Color(0xFFF2C063);
  static const chili = Color(0xFFC2362B);
  static const chiliSoft = Color(0xFFFF8A7A);
  static const paper = Color(0xFFFFFBF2);
  static const sand = Color(0xFFFBF7F0);
  static const ink = Color(0xFF1D1B2E);
  static const inkOnSaffron = Color(0xFF2A1A00);
}

/// Colours the Material scheme has no slot for.
@immutable
class LuyColors extends ThemeExtension<LuyColors> {
  const LuyColors({
    required this.coinKhr,
    required this.coinUsd,
    required this.onCoin,
    required this.ornament,
    required this.receipt,
    required this.onReceipt,
    required this.ok,
    required this.warn,
    required this.over,
    required this.glow,
  });

  final Color coinKhr;
  final Color coinUsd;
  final Color onCoin;
  final Color ornament;
  final Color receipt;
  final Color onReceipt;

  /// Income, budgets on track.
  final Color ok;

  /// Budgets close to the limit.
  final Color warn;

  /// Over budget, delete, errors.
  final Color over;

  /// The mic button's halo.
  final Color glow;

  static const light = LuyColors(
    coinKhr: LuyPalette.saffron,
    coinUsd: LuyPalette.jadeSoft,
    onCoin: LuyPalette.inkOnSaffron,
    ornament: LuyPalette.indigo,
    receipt: LuyPalette.paper,
    onReceipt: Color(0xFF2A2622),
    ok: LuyPalette.jade,
    warn: LuyPalette.amber,
    over: LuyPalette.chili,
    glow: LuyPalette.saffron,
  );

  static const dark = LuyColors(
    coinKhr: LuyPalette.saffronSoft,
    coinUsd: LuyPalette.jadeSoft,
    onCoin: LuyPalette.inkOnSaffron,
    ornament: LuyPalette.indigoMist,
    receipt: Color(0xFFF5EEDC),
    onReceipt: Color(0xFF2A2622),
    ok: LuyPalette.jadeSoft,
    warn: LuyPalette.amberSoft,
    over: LuyPalette.chiliSoft,
    glow: LuyPalette.saffronSoft,
  );

  @override
  LuyColors copyWith() => this;

  @override
  LuyColors lerp(LuyColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return LuyColors(
      coinKhr: l(coinKhr, other.coinKhr),
      coinUsd: l(coinUsd, other.coinUsd),
      onCoin: l(onCoin, other.onCoin),
      ornament: l(ornament, other.ornament),
      receipt: l(receipt, other.receipt),
      onReceipt: l(onReceipt, other.onReceipt),
      ok: l(ok, other.ok),
      warn: l(warn, other.warn),
      over: l(over, other.over),
      glow: l(glow, other.glow),
    );
  }
}

extension LuyColorsContext on BuildContext {
  LuyColors get luy => Theme.of(this).extension<LuyColors>() ?? LuyColors.light;
}

/// WCAG 2 contrast ratio between two opaque colours (1 to 21).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
