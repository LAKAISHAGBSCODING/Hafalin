import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/wide_page.dart';
import '../../domain/sync_link.dart';

/// Buka kamera dan baca QR sambungan. Null kalau dibatalkan.
Future<SyncLink?> scanSyncLink(BuildContext context) {
  if (kIsWeb) {
    // Pemindainya disimpan bersama Hafalin, bukan diambil dari situs lain.
    MobileScannerPlatform.instance.setBarcodeLibraryScriptUrl(
      Uri.base.resolve('/pemindai/index.js').toString(),
    );
  }
  return Navigator.of(context, rootNavigator: true).push<SyncLink>(
    MaterialPageRoute(builder: (_) => const WidePage(child: _ScanPage())),
  );
}

class _ScanPage extends StatefulWidget {
  const _ScanPage();

  @override
  State<_ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<_ScanPage> {
  final _camera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _done = false;
  bool _wrong = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _found(BarcodeCapture capture) {
    if (_done) return;
    for (final code in capture.barcodes) {
      final link = SyncLink.parse(code.rawValue ?? '');
      if (link == null) continue;
      _done = true;
      Navigator.of(context).pop(link);
      return;
    }
    if (capture.barcodes.isNotEmpty && !_wrong) setState(() => _wrong = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR'),
        leading: IconButton(
          tooltip: 'Batal',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(Dimens.s5),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Dimens.cardRadius),
                child: MobileScanner(
                  controller: _camera,
                  onDetect: _found,
                  errorBuilder: (context, error) => ColoredBox(
                    color: c.fill,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(Dimens.s5),
                        child: Text(
                          error.errorCode ==
                                  MobileScannerErrorCode.permissionDenied
                              ? 'Kamera belum diizinkan. Izinkan lewat '
                                    'setelan, lalu buka halaman ini lagi.'
                              : 'Kamera tidak bisa dibuka di sini. Kembali, '
                                    'lalu pakai tautan.',
                          style: t.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Dimens.s4),
            Text(
              _wrong
                  ? 'Itu bukan QR Hafalin. Pakai QR dari halaman '
                        'Sinkronisasi.'
                  : 'Di perangkat yang sudah tersambung, buka Pengaturan > '
                        'Sinkronisasi, lalu arahkan kamera ke QR-nya.',
              style: t.bodyMedium?.copyWith(
                color: _wrong ? c.error : c.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ],
        ),
      ),
    );
  }
}
