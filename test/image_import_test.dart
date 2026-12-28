import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/utils/image_import.dart';

void main() {
  test('fit longest side and never upscale', () {
    expect(imageSize(4000, 3000, 1600), (1600, 1200));
    expect(imageSize(3000, 4000, 1600), (1200, 1600));
    expect(imageSize(150, 80, 600), (150, 80));
    expect(imageSize(1, 8000, 600), (1, 600));
  });
}
