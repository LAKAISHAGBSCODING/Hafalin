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

/// Kolom pilihan. Saat diketuk membuka daftar dari bawah layar (lebih rapi di
/// HP daripada dropdown bawaan yang menutupi layar).
class PickerField<T> extends StatelessWidget {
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

  Future<void> _open(BuildContext context) async {
    final c = context.colors;
    final picked = await showModalBottomSheet<_Picked<T>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.6,
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.s5,
                0,
                Dimens.s5,
                Dimens.s2,
              ),
              child: Text(label, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: Dimens.s4),
                children: [
                  for (final o in options)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: Dimens.s5,
                      ),
                      title: Text(
                        optionLabel(o),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: o == value
                            ? TextStyle(
                                color: c.primary,
                                fontWeight: FontWeight.w700,
                              )
                            : null,
                      ),
                      trailing: o == value
                          ? Icon(Icons.check_rounded, color: c.primary)
                          : null,
                      onTap: () => Navigator.pop(ctx, _Picked(o)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null && picked.value != value) onChanged(picked.value);
  }

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(Dimens.controlRadius),
    onTap: () => _open(context),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.expand_more_rounded),
      ),
      child: Text(
        optionLabel(value),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ),
  );
}

/// Pembungkus supaya pilihan bernilai null (mis. "Semua") bisa dibedakan
/// dari menutup lembar tanpa memilih.
class _Picked<T> {
  const _Picked(this.value);
  final T value;
}
