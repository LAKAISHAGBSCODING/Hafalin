import 'browser.dart';

Browser createBrowser() => const _NoBrowser();

class _NoBrowser extends Browser {
  const _NoBrowser();
}
