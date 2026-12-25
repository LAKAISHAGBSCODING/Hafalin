import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/session_engine.dart';

void main() {
  test('bagian dan kategori ikut tersimpan dan sesi lama tetap terbaca', () {
    const o = SessionOptions(
      context: AnswerContext.bebas,
      practice: PracticeType.bebas,
      stage: 3,
      category: 'hewan',
    );
    final back = SessionOptions.fromJson(o.toJson());
    expect((back.category, back.stage), ('hewan', 3));
    expect(
      SessionOptions.fromJson({'context': 'bebas', 'practice': 'bebas'}).stage,
      isNull,
    );
  });
}
