// file: lib/screens/midtrans_webview_screen.dart

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/browser_tab_stub.dart'
    if (dart.library.js_interop) '../services/browser_tab_web.dart' as browser;
import '../widgets/app_widgets.dart';

/// Halaman pembayaran Midtrans.
///
/// Di Android/iOS memakai WebView resmi Snap. Di web, WebView tidak
/// tersedia, jadi halaman pembayaran dibuka di tab browser baru.
class MidtransWebViewScreen extends StatefulWidget {
  const MidtransWebViewScreen({super.key, required this.snapToken});

  final String snapToken;

  @override
  State<MidtransWebViewScreen> createState() => _MidtransWebViewScreenState();
}

class _MidtransWebViewScreenState extends State<MidtransWebViewScreen> {
  static const String _baseUrl = String.fromEnvironment(
    'MIDTRANS_SNAP_BASE_URL',
    defaultValue: 'https://app.sandbox.midtrans.com/snap/v2/vtweb',
  );

  WebViewController? _controller;
  bool _selesai = false;

  String get _paymentUrl => '$_baseUrl/${widget.snapToken}';

  @override
  void initState() {
    super.initState();

    if (!kIsWeb) {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onUrlChange: (change) {
              final url = change.url;
              if (url != null) _cekStatus(url);
            },
            onPageFinished: _cekStatus,
          ),
        )
        ..loadRequest(Uri.parse(_paymentUrl));
    }
  }

  /// Midtrans mengarahkan halaman ke URL finish yang membawa status_code:
  /// 200 = sukses, 201 = pending, 202 = gagal.
  void _cekStatus(String url) {
    if (_selesai) return;

    final uri = Uri.tryParse(url);
    if (uri == null) return;

    final statusCode = uri.queryParameters['status_code'];
    final transactionStatus = uri.queryParameters['transaction_status'];

    if (statusCode == '200' ||
        transactionStatus == 'settlement' ||
        transactionStatus == 'capture') {
      _tutup('success');
    } else if (statusCode == '201' || transactionStatus == 'pending') {
      _tutup('pending');
    } else if (statusCode == '202' ||
        transactionStatus == 'deny' ||
        transactionStatus == 'cancel' ||
        transactionStatus == 'expire' ||
        transactionStatus == 'failure') {
      _tutup('failed');
    }
  }

  void _tutup(String hasil) {
    if (_selesai || !mounted) return;
    _selesai = true;
    Navigator.of(context).pop(hasil);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran Midtrans'),
        leading: IconButton(
          tooltip: 'Tutup',
          icon: const Icon(Icons.close),
          onPressed: () => _tutup('failed'),
        ),
      ),
      body: kIsWeb ? _buildWebFallback() : _buildWebView(),
    );
  }

  Widget _buildWebView() {
    final controller = _controller;
    if (controller == null) {
      return const Center(child: CircularProgressIndicator(color: kPrimary));
    }
    return WebViewWidget(controller: controller);
  }

  Widget _buildWebFallback() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(kPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: kPrimary.withAlpha(18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 38,
                  color: kPrimary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Selesaikan pembayaran di browser',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: kDeep,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Halaman pembayaran Midtrans akan dibuka di tab baru. '
              'Setelah pembayaran selesai, kembali ke aplikasi ini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, height: 1.5, color: kMuted),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              text: 'Buka Halaman Pembayaran',
              icon: Icons.open_in_new,
              onPressed: () => browser.bukaTabBaru(_paymentUrl),
            ),
            const SizedBox(height: 22),
            const Text(
              'Hasil pembayaran',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: kMuted,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _tutup('success'),
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text('Saya Sudah Bayar'),
              style: OutlinedButton.styleFrom(
                foregroundColor: kPrimary,
                side: const BorderSide(color: kPrimary),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _tutup('pending'),
              icon: const Icon(Icons.schedule, size: 18),
              label: const Text('Pembayaran Masih Pending'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF8A5A12),
                side: const BorderSide(color: kGold),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => _tutup('failed'),
              child: const Text(
                'Pembayaran Gagal',
                style: TextStyle(fontSize: 12, color: Color(0xFFB3261E)),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFBEED6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: Color(0xFF8A5A12),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Di web, status pembayaran dikonfirmasi manual untuk '
                      'keperluan demo. Di Android/iOS, status dibaca otomatis '
                      'dari halaman Midtrans.',
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.45,
                        color: Color(0xFF8A5A12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
