import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Permukaan kaca untuk elemen yang melayang (bar bawah, bottom sheet).
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.borderTop = true,
    this.borderBottom = false,
  });

  final Widget child;
  final bool borderTop;
  final bool borderBottom;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final side = BorderSide(color: c.border, width: 1);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: Dimens.glassBlur,
          sigmaY: Dimens.glassBlur,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.glass,
            border: Border(
              top: borderTop ? side : BorderSide.none,
              bottom: borderBottom ? side : BorderSide.none,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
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

/// Judul bagian kecil.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Dimens.s2),
    child: Text(text, style: Theme.of(context).textTheme.labelMedium),
  );
}

/// Permukaan solid dengan garis tepi tipis.
class SurfaceBox extends StatelessWidget {
  const SurfaceBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Dimens.s4),
    this.radius = Dimens.controlRadius,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: c.border),
    );
    return Material(
      color: c.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Konfirmasi sebelum aksi yang tidak bisa dibatalkan.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final c = context.colors;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: c.error,
                  foregroundColor: c.surface,
                )
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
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
    spacing: Dimens.s2,
    runSpacing: Dimens.s2,
    children: [
      for (final o in options)
        ChoiceChip(
          label: Text(label(o)),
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
  const ListGroup({super.key, required this.children, this.indent = 64});
  final List<Widget> children;

  /// Jarak kiri garis pemisah (mengikuti posisi teks baris).
  final double indent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Dimens.cardRadius - 4),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: indent,
                endIndent: indent == 64 ? 0 : indent,
                color: c.border,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Satu baris di [ListGroup]: ikon dalam lingkaran, judul, satu kalimat,
/// dan tombol aksi kecil di kanan. Kalau [onTap] kosong, baris tampil redup
/// tanpa tombol.
class ListGroupRow extends StatelessWidget {
  const ListGroupRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.action = 'Mulai',
    this.highlight = false,
    this.onDisabledTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// Tulisan tombol di kanan, misalnya "Mulai" atau "Buka".
  final String action;

  /// Tombol diberi warna penuh (misalnya ada ulasan yang menunggu).
  final bool highlight;
  final VoidCallback? onDisabledTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap ?? onDisabledTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.s3,
            Dimens.s3,
            Dimens.s3,
            Dimens.s3,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.primary.withValues(alpha: 0.12),
                ),
                child: Icon(icon, size: 21, color: c.primary),
              ),
              const SizedBox(width: Dimens.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: t.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: t.bodySmall),
                  ],
                ),
              ),
              if (enabled) ...[
                const SizedBox(width: Dimens.s2),
                _ActionPill(label: action, filled: highlight),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol kecil membulat di kanan baris. Ketukan diteruskan ke barisnya.
class _ActionPill extends StatelessWidget {
  const _ActionPill({required this.label, required this.filled});
  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.s3 + 2,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: filled ? c.primary : c.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: filled ? c.onPrimary : c.primary,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}
