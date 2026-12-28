import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/utils/responsive.dart';

void main() {
  test('adaptive zoom uses both logical dimensions across displays', () {
    expect(interfaceScale(const Size(1366, 768), 0), closeTo(1.058, .001));
    expect(interfaceScale(const Size(1920, 1080), 0), 1.25);
    expect(interfaceScale(const Size(3440, 720), 0), lessThan(1.05));
    expect(interfaceScale(const Size(1080, 1920), 0), 1);
    expect(interfaceScale(const Size(3840, 2160), 0), 1.5);
    const physical = Size(3840, 2160);
    expect(interfaceScale(physical / 2, 0), 1.25);
    for (var width = 320; width <= 4000; width += 40) {
      for (final height in [480, 720, 900, 1080, 1440, 2160]) {
        final size = Size(width.toDouble(), height.toDouble());
        for (final choice in desktopScales) {
          final zoom = interfaceScale(size, choice);
          expect(zoom, inInclusiveRange(1.0, 1.5));
          if (width >= 1200) expect(width / zoom, greaterThanOrEqualTo(1199.9999));
        }
      }
    }
  });

  test('automatic desktop scale keeps the split and respects manual zoom', () {
    expect(interfaceScale(const Size(1920, 1200), 0), 1.25);
    expect(interfaceScale(const Size(800, 600), 0), 1);
    expect(interfaceScale(const Size(1920, 1200), 150), 1.5);
    expect(interfaceScale(const Size(1200, 900), 150), 1);
  });
}
