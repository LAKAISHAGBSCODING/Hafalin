import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/stages.dart';

void main() {
  test('tanpa kategori, kata dibagi per bagian sesuai urutan file', () {
    final words = [for (var i = 0; i < 45; i++) (i + 1, 45 - i, false)];
    final plan = StagePlan.build(words, 20);
    expect(plan.stages.length, 3);
    expect(plan.stages[0].total, 20);
    expect(plan.stages[2].total, 5);
    // Urutan file terkecil masuk bagian 1.
    expect(plan.stages[0].wordIds.first, 45);
  });

  test('bagian pertama yang belum selesai menjadi bagian sekarang', () {
    final words = [for (var i = 0; i < 30; i++) (i + 1, i, i < 10)];
    final plan = StagePlan.build(words, 10);
    expect(plan.stateOf(plan.stages[0]), StageState.done);
    expect(plan.stateOf(plan.stages[1]), StageState.current);
    expect(plan.stateOf(plan.stages[2]), StageState.locked);
    expect(plan.current!.number, 2);
    expect(plan.current!.unlearnedIds.length, 10);
  });

  test('semua hafal berarti semua bagian selesai', () {
    final plan = StagePlan.build([(1, 0, true), (2, 1, true)], 20);
    expect(plan.allDone, isTrue);
    expect(plan.current, isNull);
  });
}
