import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/session_engine.dart';

void main() {
  test('nomor tahap ikut tersimpan dan sesi lama tetap terbaca', () {
    const o = SessionOptions(
      context: AnswerContext.bebas,
      practice: PracticeType.bebas,
      stage: 3,
    );
    expect(SessionOptions.fromJson(o.toJson()).stage, 3);
    expect(
      SessionOptions.fromJson({'context': 'bebas', 'practice': 'bebas'}).stage,
      isNull,
    );
  });
}
