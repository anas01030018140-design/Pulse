import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_music/utils.dart';

void main() {
  test('duration format', () {
    expect(fmtDur(const Duration(seconds: 125)), '2:05');
  });
}
