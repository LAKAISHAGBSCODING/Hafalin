import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../core/browser.dart';
import '../../core/device.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/sync_link.dart';
import '../../services/sync_client.dart';
import 'scan_page.dart';
import 'sync_controller.dart';

/// Menyambungkan HP, laptop, dan web ke data yang sama.
class SyncPage extends ConsumerWidget {
  const SyncPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = ref.watch(syncProvider.select((s) => s.connected));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sinkronisasi'),
        automaticallyImplyLeading: false,
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/beranda'),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          Dimens.s5,
          Dimens.s3,
          Dimens.s5,
          MediaQuery.paddingOf(context).bottom + Dimens.s6,
        ),
        children: connected
            ? [const _Connected()]
            : [const _Connect()],
      ),
    );
  }
}

class _Connect extends ConsumerStatefulWidget {
  const _Connect();

  @override
  ConsumerState<_Connect> createState() => _ConnectState();
}

class _ConnectState extends ConsumerState<_Connect> {
  final _input = TextEditingController();
  String? _error;

  /// Kotak tautan hanya cadangan; cara utamanya scan QR.
  bool _typing = isLaptop;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted || text.isEmpty) return;
    setState(() {
      _input.text = text;
      _error = null;
    });
  }

  Future<void> _scan() async {
    final link = await scanSyncLink(context);
    if (link != null && mounted) await _connect(link);
  }

  Future<void> _submit() async {
    final link = SyncLink.parse(_input.text);
    if (link == null) {
      setState(() => _error = 'Tautannya tidak lengkap. Salin semuanya.');
      return;
    }
    await _connect(link);
  }

  Future<void> _connect(SyncLink link) async {
    setState(() => _error = null);
    try {
      await ref.read(syncProvider.notifier).connect(link);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e is SyncException
            ? e.problem.message
            : 'Gagal menyambungkan: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final busy = ref.watch(syncProvider.select((s) => s.busy));
    final error = _error ?? ref.watch(syncProvider.select((s) => s.problem));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pakai pembelajaran dan progres yang sama di HP, laptop, dan web. '
          'Tanpa internet Hafalin tetap jalan, lalu menyusul saat tersambung.',
          style: t.bodyMedium,
        ),
        const SizedBox(height: Dimens.s5),
        // Dibuka dari QR atau ikon laptop: tinggal setuju.
        if (launchLink case final SyncLink link)
          FilledButton(
            onPressed: busy ? null : () => _connect(link),
            child: Text(busy ? 'Menyambungkan' : 'Sambungkan $deviceName'),
          )
        else if (!isLaptop) ...[
          FilledButton.icon(
            onPressed: busy ? null : _scan,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: Text(busy ? 'Menyambungkan' : 'Scan QR'),
          ),
          const SizedBox(height: Dimens.s3),
          Text(
            'QR-nya ada di perangkat yang sudah tersambung: Pengaturan > '
            'Sinkronisasi.',
            style: t.bodyMedium?.copyWith(color: c.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
        if (error != null && !_typing) ...[
          const SizedBox(height: Dimens.s3),
          Text(
            error,
            style: t.bodyMedium?.copyWith(color: c.error),
            textAlign: TextAlign.center,
          ),
        ],
        if (launchLink == null && !_typing)
          TextButton(
            onPressed: () => setState(() => _typing = true),
            child: const Text('Pakai tautan'),
          ),
        if (_typing) ...[
          const SizedBox(height: Dimens.s4),
          TextField(
            controller: _input,
            enabled: !busy,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Tautan sambungan',
              errorText: error,
              errorMaxLines: 3,
              suffixIcon: IconButton(
                tooltip: 'Tempel',
                onPressed: busy ? null : _paste,
                icon: const Icon(Icons.content_paste_rounded),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: Dimens.s3),
          OutlinedButton(
            onPressed: busy ? null : _submit,
            child: const Text('Sambungkan'),
          ),
        ],
        if (browser.iPhone && browser.installed) ...[
          const SizedBox(height: Dimens.s4),
          Text(
            'Hafalin di Layar Utama menyimpan data terpisah dari Safari. '
            'Sambungkan sekali di sini supaya isinya sama.',
            style: t.bodyMedium,
          ),
        ],
        const SizedBox(height: Dimens.s4),
        Text(
          'Data yang sudah ada di $deviceName digabungkan, bukan dihapus. '
          'QR dan tautan sambungan membuka semua data belajarmu, jadi jangan '
          'dibagikan ke orang lain.',
          style: t.bodySmall?.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}

class _Connected extends ConsumerStatefulWidget {
  const _Connected();

  @override
  ConsumerState<_Connected> createState() => _ConnectedState();
}

class _ConnectedState extends ConsumerState<_Connected> {
  bool _showQr = false;
  bool _install = false;

  @override
  void dispose() {
    if (_install) browser.carryLink(null);
    super.dispose();
  }

  void _toggleInstall(SyncLink link) {
    setState(() => _install = !_install);
    browser.carryLink(_install ? '$link' : null);
  }

  Future<void> _copy(SyncLink link) async {
    await Clipboard.setData(ClipboardData(text: '$link'));
    if (mounted) showMessage(context, 'Tautan tersalin.');
  }

  Future<void> _disconnect() async {
    final ok = await confirm(
      context,
      title: 'Putuskan $deviceName?',
      message:
          'Data di $deviceName dan di perangkat lain tetap ada, tapi tidak '
          'lagi saling menyusul.',
      confirmLabel: 'Putuskan',
      destructive: true,
    );
    if (ok) await ref.read(syncProvider.notifier).disconnect();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(syncProvider);
    final link = s.link;
    if (link == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final now = ref.watch(clockProvider)();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListGroup(
          children: [
            ListGroupRow(
              icon: s.problem == null
                  ? Icons.cloud_done_rounded
                  : Icons.cloud_off_rounded,
              color: s.problem == null
                  ? HafalinColors.tileGreen
                  : HafalinColors.tileOrange,
              title: 'Sinkronkan sekarang',
              subtitle: s.describe(now),
              onTap: s.busy
                  ? null
                  : () => ref.read(syncProvider.notifier).syncNow(),
            ),
          ],
        ),
        if (browser.iPhone && !browser.installed) ...[
          const SizedBox(height: Dimens.s4),
          ListGroup(
            children: [
              ListGroupRow(
                icon: Icons.add_to_home_screen_rounded,
                title: 'Tambahkan ke Layar Utama',
                subtitle: 'Datamu langsung ikut.',
                onTap: () => _toggleInstall(link),
              ),
            ],
          ),
          if (_install) ...[
            const SizedBox(height: Dimens.s3),
            Text(
              '1. Tetap di halaman ini, lalu ketuk tombol Bagikan di Safari.\n'
              '2. Pilih Tambah ke Layar Utama, lalu Tambah.\n'
              '3. Buka Hafalin dari ikon barunya.\n\n'
              'Ikon lama boleh dihapus kalau isinya memang kosong, karena '
              'datanya ikut terhapus.',
              style: t.bodyMedium,
            ),
          ],
        ],
        const SizedBox(height: Dimens.s6),
        const SectionLabel('Tambah perangkat'),
        ListGroup(
          children: [
            ListGroupRow(
              icon: Icons.qr_code_rounded,
              title: _showQr ? 'Sembunyikan QR' : 'Tampilkan QR',
              subtitle: 'Scan dari HP yang mau disambungkan.',
              onTap: () => setState(() => _showQr = !_showQr),
            ),
            ListGroupRow(
              icon: Icons.link_rounded,
              color: HafalinColors.tileIndigo,
              title: 'Salin tautan',
              subtitle: 'Kalau kameranya tidak bisa dipakai.',
              onTap: () => _copy(link),
            ),
          ],
        ),
        if (_showQr) ...[
          const SizedBox(height: Dimens.s4),
          Center(child: _Qr('$link')),
        ],
        const SizedBox(height: Dimens.s4),
        Text(
          'Android: buka aplikasi Hafalin > Pengaturan > Sinkronisasi > Scan '
          'QR.\niPhone: scan dengan kamera untuk membuka versi web di '
          'Safari.\n\n'
          'QR ini membuka semua data belajarmu. Pakai hanya untuk perangkatmu '
          'sendiri.',
          style: t.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: Dimens.s6),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: c.error),
          onPressed: _disconnect,
          child: Text('Putuskan $deviceName'),
        ),
      ],
    );
  }
}

/// QR selalu hitam di atas putih supaya terbaca kamera di tema apa pun.
class _Qr extends StatelessWidget {
  const _Qr(this.data);
  final String data;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'QR sambungan',
    child: Container(
      width: 240,
      height: 240,
      padding: const EdgeInsets.all(Dimens.s4),
      decoration: BoxDecoration(
        color: HafalinColors.qrLight,
        borderRadius: BorderRadius.circular(Dimens.groupRadius),
      ),
      child: CustomPaint(painter: _QrPainter(data)),
    ),
  );
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data)
    : _image = QrImage(
        QrCode.fromData(
          data: data,
          errorCorrectLevel: QrErrorCorrectLevel.M,
        ),
      );

  final String data;
  final QrImage _image;

  @override
  void paint(Canvas canvas, Size size) {
    final n = _image.moduleCount;
    final cell = size.shortestSide / n;
    final paint = Paint()
      ..color = HafalinColors.qrDark
      ..isAntiAlias = false;
    for (var row = 0; row < n; row++) {
      for (var col = 0; col < n; col++) {
        if (_image.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell, cell),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}
