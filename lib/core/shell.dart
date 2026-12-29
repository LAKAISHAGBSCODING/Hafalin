import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';
import 'widgets/wide_page.dart';

/// Kerangka dengan navigasi bawah: Beranda, Statistik, Pengaturan.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.insights_outlined, Icons.insights_rounded, 'Statistik'),
    (Icons.settings_outlined, Icons.settings_rounded, 'Pengaturan'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    void open(int i) =>
        shell.goBranch(i, initialLocation: i == shell.currentIndex);
    if (MediaQuery.sizeOf(context).width >= wideLayout) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SideMenu(current: shell.currentIndex, onOpen: open),
            Expanded(child: WidePage(maxWidth: 820, child: shell)),
          ],
        ),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: BottomBar(
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: _NavItem(
                      icon: i == shell.currentIndex
                          ? _items[i].$2
                          : _items[i].$1,
                      label: _items[i].$3,
                      selected: i == shell.currentIndex,
                      color: i == shell.currentIndex
                          ? c.primary
                          : c.textSecondary,
                      onTap: () => open(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Menu samping untuk layar lebar.
class _SideMenu extends StatelessWidget {
  const _SideMenu({required this.current, required this.onOpen});
  final int current;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.border, width: 0.5)),
      ),
      padding: const EdgeInsets.all(Dimens.s3),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.s3,
                Dimens.s3,
                Dimens.s3,
                Dimens.s4,
              ),
              child: Text(
                'Hafalin',
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            for (final (i, item) in AppShell._items.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: Dimens.s1),
                child: Semantics(
                  selected: i == current,
                  button: true,
                  child: Material(
                    color: i == current ? c.fill : Colors.transparent,
                    borderRadius: BorderRadius.circular(Dimens.controlRadius),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onOpen(i),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Dimens.s3,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                i == current ? item.$2 : item.$1,
                                color: i == current
                                    ? c.primary
                                    : c.textSecondary,
                              ),
                              const SizedBox(width: Dimens.s3),
                              Expanded(
                                child: Text(
                                  item.$3,
                                  style: t.bodyLarge?.copyWith(
                                    color: i == current ? c.primary : c.text,
                                    fontWeight: i == current
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}
