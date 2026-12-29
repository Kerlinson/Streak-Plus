import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/settings/data/photo_style.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();
  test('photo style bounds, theme paths and tab selection', () {
    final s = PhotoStyle.decode('wrong')
        .set('zoom', 5)
        .set('opacity', -2)
        .set('separate', true)
        .set('dark', 'night')
        .set('screen.todos', false)
        .rotate(270);
    expect(s.angle, -90);
    expect(s.alpha, 0);
    expect(s.zoom, 3);
    expect(s.resetFrame().zoom, 1);
    expect(s.applies('todos'), isFalse);
    expect(s.applies('focus'), isFalse);
    expect(s.pathFor('base', true), 'night');
    expect(s.pathFor('base', false), 'base');
  });
  test('wallpaper settings survive restart', () async {
    final c = SettingsController();
    addTearDown(c.dispose);
    await c.saveWallpaper('test.jpg', const PhotoStyle().set('opacity', 35));
    await c.reloadFromStore();
    expect(c.appBackground, 4);
    expect(c.bgImage, 'test.jpg');
    expect(c.wallpaper.alpha, .35);
  });
}
