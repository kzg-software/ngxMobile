import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/theme/tokens.dart';
import '../features/documents/document_detail_page.dart';
import '../shared/widgets/states.dart';
import 'router.dart';

/// The document shown in the detail pane next to the list (tablets and other
/// wide windows), or null.
final documentPaneProvider = NotifierProvider<DocumentPaneController, int?>(DocumentPaneController.new);

class DocumentPaneController extends Notifier<int?> {
  @override
  int? build() => null;

  void show(int documentId) => state = documentId;

  void close() => state = null;
}

/// Marks the part of the app that has a detail pane: lists inside open
/// documents there instead of on a new page. Placed by the app shell only
/// when the window is wide enough for list and details side by side.
class DocumentPaneScope extends InheritedWidget {
  const DocumentPaneScope({super.key, required this.enabled, required super.child});

  /// Whether the detail pane is shown; kept in the tree either way so that
  /// resizing does not rebuild the pages below.
  final bool enabled;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DocumentPaneScope>()?.enabled ?? false;

  @override
  bool updateShouldNotify(DocumentPaneScope oldWidget) => enabled != oldWidget.enabled;
}

/// Opens a document: in the detail pane when there is one, otherwise as a
/// page of its own.
void openDocument(BuildContext context, WidgetRef ref, int documentId) {
  if (DocumentPaneScope.of(context)) {
    ref.read(documentPaneProvider.notifier).show(documentId);
  } else {
    context.push(Routes.document(documentId));
  }
}

/// Whether [documentId] is the document shown in the detail pane (to
/// highlight it in lists).
bool isInDocumentPane(BuildContext context, WidgetRef ref, int documentId) =>
    DocumentPaneScope.of(context) && ref.watch(documentPaneProvider) == documentId;

/// The detail pane: the selected document, or a hint to pick one.
class DocumentPane extends ConsumerWidget {
  const DocumentPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(documentPaneProvider);
    final l = context.l10n;
    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.short),
      child: id == null
          ? ColoredBox(
              key: const ValueKey('document-pane-empty'),
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              child: EmptyState(
                icon: Icons.description_outlined,
                title: l.selectDocument,
                message: l.selectDocumentMessage,
              ),
            )
          : DocumentDetailPage(
              key: ValueKey('document-pane-$id'),
              documentId: id,
              onClose: ref.read(documentPaneProvider.notifier).close,
            ),
    );
  }
}
