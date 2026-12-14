import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/theme/tokens.dart';
import '../features/upload/add_document_sheet.dart';
import 'document_pane.dart';
import 'providers.dart';
import 'router.dart';

class _Destination {
  const _Destination(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Adaptive navigation: bottom navigation bar on phones, navigation rail with
/// an "add document" button on tablets / landscape. Wide windows (tablets in
/// landscape, desktops) show documents next to the list ([DocumentPane]).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _go(int index) => shell.goBranch(index, initialLocation: index == shell.currentIndex);

  /// Branches that are lists of documents: the detail pane is always shown
  /// there (with a hint while nothing is selected).
  static const _listBranches = {1, 2, 3};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final destinations = [
      _Destination(Icons.home_outlined, Icons.home_rounded, l.navHome),
      _Destination(Icons.description_outlined, Icons.description_rounded, l.navDocuments),
      _Destination(Icons.search_outlined, Icons.search_rounded, l.navSearch),
      _Destination(Icons.star_outline_rounded, Icons.star_rounded, l.navFavorites),
      _Destination(Icons.menu_rounded, Icons.menu_open_rounded, l.navMore),
    ];
    final size = WindowSize.of(context);
    // List and details side by side need width and some height: not on
    // phones turned sideways.
    final paneMode = size == WindowSize.expanded && MediaQuery.sizeOf(context).height >= 480;
    final paneDocument = ref.watch(documentPaneProvider);
    if (!paneMode && paneDocument != null) {
      // The window got too narrow for the pane (e.g. the tablet was turned):
      // keep the document open as a page of its own.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (ref.read(documentPaneProvider) != paneDocument || !context.mounted) return;
        ref.read(documentPaneProvider.notifier).close();
        GoRouter.of(context).push(Routes.document(paneDocument));
      });
    }

    if (size.isCompact) {
      final floating = ref.watch(settingsProvider.select((s) => s.floatingNavBar));
      final labels = [for (final d in destinations) d.label];
      Widget navigationBar({double? height, Color? background}) => NavigationBar(
        height: height,
        backgroundColor: background,
        elevation: background == null ? null : 0,
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _go,
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
              tooltip: d.label,
            ),
        ],
      );
      return Scaffold(
        // The floating bar lies above the content; the body gets its height
        // as bottom padding so lists can scroll out from under it.
        extendBody: floating,
        // Scaffold adds the bar height to the body's padding, but floating
        // action buttons of the pages only respect the view padding – lift
        // them above the floating bar as well.
        body: floating
            ? Builder(
                builder: (context) {
                  final media = MediaQuery.of(context);
                  return MediaQuery(
                    data: media.copyWith(
                      viewPadding: media.viewPadding.copyWith(
                        bottom: media.padding.bottom > media.viewPadding.bottom
                            ? media.padding.bottom
                            : media.viewPadding.bottom,
                      ),
                    ),
                    child: shell,
                  );
                },
              )
            : shell,
        // The Builder's context is inside the Scaffold, whose MediaQuery no
        // longer contains the status bar inset – copying the shell's
        // MediaQuery would add that inset on top of the navigation bar.
        bottomNavigationBar: Builder(
          builder: (context) {
            final media = MediaQuery.of(context);
            if (!floating) {
              return MediaQuery(
                data: media.copyWith(textScaler: navLabelScaler(context, labels)),
                child: navigationBar(),
              );
            }
            final scheme = Theme.of(context).colorScheme;
            return Padding(
              padding: EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, media.padding.bottom + Insets.md),
              child: Material(
                key: const ValueKey('floating-navigation-bar'),
                color: scheme.surfaceContainerHigh,
                elevation: 3,
                shadowColor: scheme.shadow,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: MediaQuery(
                  data: media
                      .removePadding(removeBottom: true, removeLeft: true, removeRight: true)
                      .copyWith(textScaler: navLabelScaler(context, labels, width: media.size.width - 2 * Insets.lg)),
                  child: navigationBar(height: 68, background: Colors.transparent),
                ),
              ),
            );
          },
        ),
      );
    }

    final showPane = paneMode && (paneDocument != null || _listBranches.contains(shell.currentIndex));
    return PopScope(
      // Back closes the document in the pane first.
      canPop: !showPane || paneDocument == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(documentPaneProvider.notifier).close();
      },
      child: Scaffold(
        body: SafeArea(
          top: false,
          bottom: false,
          right: false,
          child: Row(
            children: [
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: NavigationRail(
                  selectedIndex: shell.currentIndex,
                  onDestinationSelected: _go,
                  labelType: NavigationRailLabelType.all,
                  groupAlignment: -0.85,
                  leading: Padding(
                    padding: const EdgeInsets.only(top: Insets.lg, bottom: Insets.sm),
                    child: FloatingActionButton(
                      heroTag: 'rail-add-document',
                      elevation: 0,
                      tooltip: l.addDocument,
                      onPressed: () => showAddDocumentSheet(context, ref),
                      child: const Icon(Icons.add),
                    ),
                  ),
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: Insets.lg),
                        child: IconButton(
                          tooltip: l.settings,
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () => context.push(Routes.settings),
                        ),
                      ),
                    ),
                  ),
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label),
                      ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: DocumentPaneScope(
                  enabled: paneMode,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final listWidth = showPane
                          ? (constraints.maxWidth * 0.42).clamp(360.0, 520.0)
                          : constraints.maxWidth;
                      return Row(
                        children: [
                          SizedBox(width: listWidth, child: shell),
                          if (showPane) ...[const VerticalDivider(width: 1), const Expanded(child: DocumentPane())],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text scaling for the bottom navigation labels: follows the system font size
/// as far as the longest label still fits on one line (capped at 1.3), so
/// large font settings never wrap labels like "Dokumente" or "Favoriten".
@visibleForTesting
TextScaler navLabelScaler(BuildContext context, List<String> labels, {double? width}) {
  final media = MediaQuery.of(context);
  final style =
      (Theme.of(context).navigationBarTheme.labelTextStyle?.resolve({WidgetState.selected}) ??
      Theme.of(context).textTheme.labelMedium)!;
  // Each destination gets an equal share of the width minus a little padding.
  final available = (width ?? media.size.width) / labels.length - 8;
  var widest = 0.0;
  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    if (painter.width > widest) widest = painter.width;
    painter.dispose();
  }
  final system = media.textScaler.scale(100) / 100;
  final fitting = widest > 0 ? available / widest : system;
  // Never below 0.6 so labels stay readable even on very narrow screens.
  return TextScaler.linear(system.clamp(0.6, 1.3).clamp(0.6, fitting.clamp(0.6, 1.3)));
}
