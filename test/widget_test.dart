import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/core/theme/app_colors.dart';
import 'package:hafalin/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  final light = AppTheme.light().extension<HafalinColors>()!;
  final dark = AppTheme.dark().extension<HafalinColors>()!;

  test('tema terang dan gelap memakai warna dari blueprint', () {
    expect(light.primary.toARGB32(), 0xFF005CD0);
    expect(dark.primary.toARGB32(), 0xFF3B96FF);
    expect(light.background.toARGB32(), 0xFFF2F2F7);
    expect(dark.background.toARGB32(), 0xFF000000);
  });

  test('semua warna tulisan terbaca (kontras minimal 4,5)', () {
    for (final (name, c) in [('terang', light), ('gelap', dark)]) {
      final pairs = <String, (Color, Color)>{
        'tombol utama': (c.onPrimary, c.primary),
        'tombol tenang': (c.primary, c.fill),
        'cari': (c.textSecondary, c.fill),
        for (final (label, fg) in [
          ('teks', c.text),
          ('teks kedua', c.textSecondary),
          ('biru', c.primary),
          ('benar', c.success),
          ('salah', c.error),
          ('hampir', c.warning),
        ]) ...{
          '$label di latar': (fg, c.background),
          '$label di permukaan': (fg, c.surface),
        },
        for (final (label, fg) in [
          ('benar', c.success),
          ('salah', c.error),
          ('hampir', c.warning),
        ])
          '$label di pesan hasil': (
            fg,
            Color.alphaBlend(c.tint(fg), c.background),
          ),
      };
      for (final e in pairs.entries) {
        expect(
          _contrast(e.value.$1, e.value.$2),
          greaterThanOrEqualTo(4.5),
          reason: '$name: ${e.key}',
        );
      }
    }
  });
}
