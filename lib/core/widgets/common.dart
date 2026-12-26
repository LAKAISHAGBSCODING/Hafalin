import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSlidingSegmentedControl, CupertinoSwitch;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Bar bawah: permukaan padat dengan garis tipis di atas. Tanpa blur supaya
/// gulir tetap lancar di HP lama.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border, width: 0.5)),
      ),
      child: child,
    );
  }
}

/// Mengecil sedikit saat ditekan, lalu kembali. Hanya mengubah skala, jadi
/// ringan. [child] tetap menerima ketukannya sendiri.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && (widget.enabled || !v)) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? 0.975 : 1,
      duration: Motion.of(context, Motion.press),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

/// Tampilan memuat.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'Memuat...'});
  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        const SizedBox(height: Dimens.s3),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

/// Tampilan kosong dengan satu aksi opsional.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Dimens.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: context.colors.textSecondary),
            const SizedBox(height: Dimens.s4),
            Text(title, style: t.titleMedium, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: Dimens.s2),
              Text(
                message!,
                style: t.bodyMedium?.copyWith(
                  color: context.colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: Dimens.s5), action!],
          ],
        ),
      ),
    );
  }
}

/// Tampilan error yang jelas, dengan tombol coba lagi.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => EmptyView(
    icon: Icons.error_outline,
    title: 'Ada yang tidak beres',
    message: 'Data tidak bisa dimuat. ($error)',
    action: onRetry == null
        ? null
        : OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
  );
}

/// Menampilkan AsyncValue dengan tampilan memuat dan error yang konsisten.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => value.when(
    skipLoadingOnReload: true,
    data: data,
    loading: () => const LoadingView(),
    error: (e, _) => ErrorView(error: e, onRetry: onRetry),
  );
}

/// Garis progres tipis memakai biru utama.
class ThinProgress extends StatelessWidget {
  const ThinProgress({super.key, required this.value, this.height = 6});
  final double value;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0, 1)),
      duration: Motion.of(context, Motion.appear),
      builder: (_, v, _) => LinearProgressIndicator(
        value: v,
        minHeight: height,
        color: context.colors.primary,
        backgroundColor: context.colors.border,
      ),
    ),
  );
}

/// Judul bagian kecil di atas kelompok.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Dimens.s1, 0, Dimens.s1, Dimens.s2),
    child: Text(text, style: Theme.of(context).textTheme.labelMedium),
  );
}

/// Permukaan solid membulat.
class SurfaceBox extends StatelessWidget {
  const SurfaceBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Dimens.s4),
    this.radius = Dimens.groupRadius,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    return onTap == null ? box : Pressable(child: box);
  }
}

/// Kotak pesan di tengah: judul, isi, lalu tombol dipisah garis tipis.
/// Mengembalikan true untuk [confirmLabel], false untuk [cancelLabel], dan
/// null kalau ditutup tanpa memilih.
Future<bool?> showAlert(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
  TextAlign align = TextAlign.center,
}) => showDialog<bool>(
  context: context,
  builder: (ctx) {
    final c = ctx.colors;
    final t = Theme.of(ctx).textTheme;
    Widget button(String label, bool value, {bool bold = false}) => InkWell(
      onTap: () => Navigator.pop(ctx, value),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.all(Dimens.s3),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: t.titleMedium?.copyWith(
            color: value && destructive ? c.error : c.primary,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
    return Dialog(
      insetPadding: const EdgeInsets.all(Dimens.s8),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(Dimens.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: t.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: Dimens.s2),
                    Text(message, style: t.bodyMedium, textAlign: align),
                  ],
                ),
              ),
              Divider(height: 1, color: c.border),
              if (cancelLabel == null)
                button(confirmLabel, true, bold: true)
              else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: button(cancelLabel, false)),
                      VerticalDivider(width: 1, color: c.border),
                      Expanded(child: button(confirmLabel, true, bold: true)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  },
);

/// Konfirmasi sebelum aksi yang tidak bisa dibatalkan.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async =>
    await showAlert(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: 'Batal',
      destructive: destructive,
    ) ??
    false;

/// Satu pilihan di [showActions].
class SheetAction<T> {
  const SheetAction(
    this.value,
    this.label,
    this.icon, {
    this.destructive = false,
  });
  final T value;
  final String label;
  final IconData icon;
  final bool destructive;
}

/// Menu pilihan yang muncul dari bawah, dengan tombol Batal terpisah.
Future<T?> showActions<T>(
  BuildContext context, {
  required String title,
  required List<SheetAction<T>> actions,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  builder: (ctx) {
    final c = ctx.colors;
    final t = Theme.of(ctx).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Dimens.s3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListGroup(
              indent: 0,
              children: [
                Padding(
                  padding: const EdgeInsets.all(Dimens.s3),
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                for (final a in actions)
                  InkWell(
                    onTap: () => Navigator.pop(ctx, a.value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimens.s4,
                        vertical: 17,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              a.label,
                              style: t.bodyLarge?.copyWith(
                                fontSize: 17,
                                color: a.destructive ? c.error : c.text,
                              ),
                            ),
                          ),
                          Icon(
                            a.icon,
                            size: 22,
                            color: a.destructive ? c.error : c.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Dimens.s2),
            SizedBox(
              height: 56,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.surface,
                  foregroundColor: c.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Dimens.groupRadius),
                  ),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
            ),
          ],
        ),
      ),
    );
  },
);

/// Pilihan berderet dengan penanda yang bergeser.
class Segments<T extends Object> extends StatelessWidget {
  const Segments({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<T>(
        groupValue: selected,
        backgroundColor: c.fill,
        thumbColor: dark ? HafalinColors.segmentThumbDark : c.surface,
        padding: const EdgeInsets.all(3),
        onValueChanged: (v) {
          if (v != null && v != selected) onSelected(v);
        },
        children: {
          for (final v in values)
            v: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimens.s1,
                vertical: 11,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label(v),
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14,
                    fontWeight: v == selected
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: c.text,
                  ),
                ),
              ),
            ),
        },
      ),
    );
  }
}

/// Baris dengan saklar. Seluruh baris bisa diketuk.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimens.s4,
            vertical: Dimens.s3,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.bodyLarge),
                    if (subtitle != null) Text(subtitle!, style: t.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: Dimens.s3),
              CupertinoSwitch(
                value: value,
                activeTrackColor: HafalinColors.tileGreen,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Kotak cari yang sama di semua halaman, serupa dengan kotak cari di Beranda.
InputDecoration searchDecoration(
  BuildContext context,
  String hint, {
  Widget? suffixIcon,
}) {
  final c = context.colors;
  final none = OutlineInputBorder(
    borderRadius: BorderRadius.circular(Dimens.controlRadius),
    borderSide: BorderSide.none,
  );
  return InputDecoration(
    hintText: hint,
    fillColor: c.fill,
    contentPadding: const EdgeInsets.symmetric(vertical: Dimens.s3),
    prefixIcon: Icon(Icons.search_rounded, color: c.textSecondary),
    suffixIcon: suffixIcon,
    border: none,
    enabledBorder: none,
  );
}

/// Tombol pilihan angka (5, 10, 15 ...) yang ringkas.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> options;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    // Area sentuh pilihan (48) sudah memberi jarak antarbaris.
    spacing: Dimens.s2,
    children: [
      for (final o in options)
        ChoiceChip(
          // Lebar minimal supaya pilihan pendek tetap sejajar dengan judulnya.
          label: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 20),
            child: Text(label(o), textAlign: TextAlign.center),
          ),
          selected: o == selected,
          showCheckmark: false,
          onSelected: (_) => onSelected(o),
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
    ],
  );
}

/// Kolom pilihan berbentuk dropdown. Daftarnya muncul tepat di bawah kolom,
/// selebar kolom, dengan sudut membulat dan tinggi terbatas.
class PickerField<T> extends StatefulWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> options;
  final String Function(T) optionLabel;
  final ValueChanged<T> onChanged;

  @override
  State<PickerField<T>> createState() => _PickerFieldState<T>();
}

class _PickerFieldState<T> extends State<PickerField<T>> {
  final _controller = MenuController();
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, box) => MenuAnchor(
        controller: _controller,
        alignmentOffset: const Offset(0, 6),
        onOpen: () => setState(() => _open = true),
        onClose: () => setState(() => _open = false),
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(c.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(8),
          shadowColor: WidgetStatePropertyAll(
            Colors.black.withValues(alpha: 0.25),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: Dimens.s1),
          ),
          minimumSize: WidgetStatePropertyAll(Size(box.maxWidth, 0)),
          maximumSize: WidgetStatePropertyAll(Size(box.maxWidth, 320)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Dimens.controlRadius + 2),
              side: BorderSide(color: c.border),
            ),
          ),
        ),
        menuChildren: [
          for (final o in widget.options)
            MenuItemButton(
              style: MenuItemButton.styleFrom(
                minimumSize: Size(box.maxWidth, 48),
                maximumSize: Size(box.maxWidth, 48),
                padding: const EdgeInsets.symmetric(horizontal: Dimens.s4),
                backgroundColor: o == widget.value
                    ? c.primary.withValues(alpha: 0.10)
                    : null,
              ),
              trailingIcon: o == widget.value
                  ? Icon(Icons.check_rounded, size: 20, color: c.primary)
                  : null,
              onPressed: () {
                if (o != widget.value) widget.onChanged(o);
              },
              child: SizedBox(
                width: box.maxWidth - Dimens.s4 * 2 - 28,
                child: Text(
                  widget.optionLabel(o),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyLarge?.copyWith(
                    color: o == widget.value ? c.primary : c.text,
                    fontWeight: o == widget.value
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
        builder: (context, controller, _) => InkWell(
          borderRadius: BorderRadius.circular(Dimens.controlRadius),
          onTap: () =>
              controller.isOpen ? controller.close() : controller.open(),
          child: InputDecorator(
            isFocused: _open,
            decoration: InputDecoration(
              labelText: widget.label,
              suffixIcon: AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: Motion.of(context, Motion.appear),
                child: const Icon(Icons.expand_more_rounded),
              ),
            ),
            child: Text(
              widget.optionLabel(widget.value),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}

/// Muncul halus: memudar masuk sambil naik sedikit. Dipakai untuk pesan
/// hasil jawaban dan elemen yang baru tampil.
class Appear extends StatelessWidget {
  const Appear({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final d = Motion.of(context, Motion.appear);
    if (d == Duration.zero) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: d,
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 8),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Kelompok baris dalam satu wadah membulat, dipisah garis tipis.
class ListGroup extends StatelessWidget {
  const ListGroup({super.key, required this.children, this.indent = 60});
  final List<Widget> children;

  /// Jarak kiri garis pemisah (mengikuti posisi teks baris).
  final double indent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(Dimens.groupRadius),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 0.5,
                thickness: 0.5,
                indent: indent,
                color: c.border,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Ikon putih di kotak berwarna, seperti di Setelan iPhone.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, this.color, {super.key, this.size = 32});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(size * 0.27),
    ),
    child: Icon(icon, size: size * 0.62, color: HafalinColors.onTile),
  );
}

/// Satu baris di [ListGroup]: ikon berwarna, judul, satu kalimat, dan panah.
/// Kalau [onTap] kosong, baris tampil redup tanpa panah.
class ListGroupRow extends StatelessWidget {
  const ListGroupRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle = '',
    this.color = HafalinColors.tileBlue,
    this.value,
    this.badge = 0,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// Nilai singkat di kanan, misalnya jam pengingat.
  final String? value;

  /// Jumlah yang menunggu. 0 berarti tidak ditampilkan.
  final int badge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.s4,
            Dimens.s3,
            Dimens.s3,
            Dimens.s3,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Row(
              children: [
                IconTile(icon, enabled ? color : HafalinColors.tileGray),
                const SizedBox(width: Dimens.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: t.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (subtitle.isNotEmpty)
                        Text(subtitle, style: t.bodySmall),
                    ],
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: Dimens.s2),
                  Text(
                    value!,
                    style: t.bodyLarge?.copyWith(color: c.textSecondary),
                  ),
                ],
                if (badge > 0) ...[
                  const SizedBox(width: Dimens.s2),
                  Container(
                    constraints: const BoxConstraints(minWidth: 26),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$badge',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: c.onPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (enabled)
                  Icon(
                    Icons.chevron_right_rounded,
                    color: c.textSecondary.withValues(alpha: 0.6),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris [index] dari [count] di daftar panjang yang tampil sebagai satu
/// kelompok membulat. Untuk ListView.builder, jadi baris di luar layar tidak
/// ikut dibangun.
class GroupedItem extends StatelessWidget {
  const GroupedItem({
    super.key,
    required this.index,
    required this.count,
    required this.child,
    this.indent = Dimens.s4,
  });

  final int index;
  final int count;
  final double indent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const radius = Radius.circular(Dimens.groupRadius);
    final last = index == count - 1;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.vertical(
        top: index == 0 ? radius : Radius.zero,
        bottom: last ? radius : Radius.zero,
      ),
      clipBehavior: index == 0 || last ? Clip.antiAlias : Clip.none,
      child: Column(
        children: [
          child,
          if (!last)
            Divider(
              height: 0.5,
              thickness: 0.5,
              indent: indent,
              color: c.border,
            ),
        ],
      ),
    );
  }
}
