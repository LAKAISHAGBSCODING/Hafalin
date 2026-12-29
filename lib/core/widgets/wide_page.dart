import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Lebar layar yang dianggap laptop: menu pindah ke samping.
const wideLayout = 900.0;

/// Menahan isi halaman supaya tidak melar di layar lebar. Di HP tidak
/// berpengaruh.
class WidePage extends StatelessWidget {
  const WidePage({super.key, required this.child, this.maxWidth = 760});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.background,
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    ),
  );
}
