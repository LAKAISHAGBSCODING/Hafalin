import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/core/theme/app_colors.dart';
import 'package:hafalin/core/theme/app_theme.dart';

void main() {
  test('tema terang dan gelap memakai warna dari blueprint', () {
    final light = AppTheme.light().extension<HafalinColors>()!;
    final dark = AppTheme.dark().extension<HafalinColors>()!;
    expect(light.primary.toARGB32(), 0xFF1F5FD6);
    expect(dark.primary.toARGB32(), 0xFF7FB0FF);
    expect(light.background.toARGB32(), 0xFFF3F7FD);
    expect(dark.background.toARGB32(), 0xFF0C1524);
  });
}
