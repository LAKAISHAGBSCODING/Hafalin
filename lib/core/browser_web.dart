import 'dart:js_interop';

import 'browser.dart';

/// Isinya ada di web/halaman.js.
@JS('hafalinHalaman')
external _Page get _page;

extension type _Page(JSObject _) implements JSObject {
  external bool iphone();
  external bool terpasang();
  external bool muatUlang(String tautan);
  external String ambilTertunda();
  external void bawaTautan(String tautan);
  external bool diputus();
  external void catatPutus(bool ya);
}

Browser createBrowser() => const _WebBrowser();

class _WebBrowser extends Browser {
  const _WebBrowser();

  @override
  bool get iPhone => _page.iphone();
  @override
  bool get installed => _page.terpasang();
  @override
  bool get disconnected => _page.diputus();
  @override
  void markDisconnected(bool value) => _page.catatPutus(value);
  @override
  bool reload(String pending) => _page.muatUlang(pending);
  @override
  String takePending() => _page.ambilTertunda();
  @override
  void carryLink(String? link) => _page.bawaTautan(link ?? '');
}
