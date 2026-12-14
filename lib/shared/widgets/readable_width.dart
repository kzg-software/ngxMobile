import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';

/// Centers [child] at a readable width ([readableWidth]) on tablets and other
/// wide windows; no effect on phones.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: readableWidth),
      child: child,
    ),
  );
}
