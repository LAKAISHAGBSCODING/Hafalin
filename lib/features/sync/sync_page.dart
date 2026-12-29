import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../core/device.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/sync_link.dart';
import '../../services/sync_client.dart';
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
  late final _input = TextEditingController(
    text: launchLink == null ? '' : '$launchLink',
  );
  String? _error;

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

  Future<void> _connect() async {
    final link = SyncLink.parse(_input.text);
    if (link == null) {
      setState(() => _error = 'Tautannya tidak lengkap. Salin semuanya.');
      return;
    }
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pakai pembelajaran dan progres yang sama di HP, laptop, dan web. '
          'Tanpa internet Hafalin tetap jalan, lalu menyusul saat tersambung.',
          style: t.bodyMedium,
        ),
        const SizedBox(height: Dimens.s5),
        const SectionLabel('Tautan sambungan'),
        TextField(
          controller: _input,
          enabled: !busy,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: 'https://…',
            errorText: _error,
            errorMaxLines: 3,
            suffixIcon: IconButton(
              tooltip: 'Tempel',
              onPressed: busy ? null : _paste,
              icon: const Icon(Icons.content_paste_rounded),
            ),
          ),
          onSubmitted: (_) => _connect(),
        ),
        const SizedBox(height: Dimens.s3),
        FilledButton(
          onPressed: busy ? null : _connect,
          child: Text(busy ? 'Menyambungkan' : 'Sambungkan $deviceName'),
        ),
        const SizedBox(height: Dimens.s4),
        Text(
          'Data yang sudah ada di $deviceName digabungkan, bukan dihapus. '
          'Tautan ini membuka semua data belajarmu, jadi jangan dibagikan ke '
          'orang lain.',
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
        const SizedBox(height: Dimens.s6),
        const SectionLabel('Tambah perangkat'),
        ListGroup(
          children: [
            ListGroupRow(
              icon: Icons.qr_code_rounded,
              title: _showQr ? 'Sembunyikan QR' : 'Tampilkan QR',
              subtitle: 'Scan dengan kamera untuk membuka versi web.',
              onTap: () => setState(() => _showQr = !_showQr),
            ),
            ListGroupRow(
              icon: Icons.link_rounded,
              color: HafalinColors.tileIndigo,
              title: 'Salin tautan',
              subtitle:
                  'Tempel di halaman ini pada aplikasi HP atau laptop lain.',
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
          'QR dan tautan ini membuka semua data belajarmu. Pakai hanya untuk '
          'perangkatmu sendiri.\n\nDi iPhone: salin dulu tautannya, buka '
          'versi web, pilih Bagikan > Tambah ke Layar Utama, lalu buka dari '
          'sana dan tempel tautannya sekali di sini.',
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
