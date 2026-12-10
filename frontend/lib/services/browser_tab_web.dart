import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Buka URL di tab browser baru. Dipakai sebagai pengganti WebView di web.
void bukaTabBaru(String url) {
  globalContext.callMethod('open'.toJS, url.toJS, '_blank'.toJS);
}
