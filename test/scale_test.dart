import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/utils/responsive.dart';

void main() {
  test('automatic desktop scale keeps the split and respects manual zoom', () {
    expect(interfaceScale(const Size(1920, 1200), 0), 1.25);
    expect(interfaceScale(const Size(800, 600), 0), 1);
    expect(interfaceScale(const Size(1920, 1200), 150), 1.5);
    expect(interfaceScale(const Size(1200, 900), 150), 1);
  });
}
