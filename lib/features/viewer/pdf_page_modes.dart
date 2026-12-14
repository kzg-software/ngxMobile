import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../domain/models/app_settings.dart';

/// Layout of the PDF viewer for a [PdfPageMode].
PdfPageLayoutStrategy pdfLayoutFor(PdfPageMode mode) => switch (mode) {
  PdfPageMode.continuous => const SequentialPagesLayout(),
  PdfPageMode.single => const SequentialPagesLayout(scrollDirection: Axis.horizontal, fitMode: PdfFitMode.fit),
  PdfPageMode.facing => const HorizontalFacingPagesLayout(),
};

/// Page turning for a [PdfPageMode]; null scrolls continuously.
PdfPaging? pdfPagingFor(PdfPageMode mode) => mode == PdfPageMode.continuous ? null : const PdfPaging();

/// Two pages side by side like an open book, turned sideways. The first page
/// (the cover) is shown alone, so even pages are on the left.
///
/// In a portrait view two pages would be tiny, so there every page is shown
/// alone (like e-book readers do). Each spread is fitted into the view and,
/// when paged, gets a slot as wide as the view, so neighbours never peek in.
class HorizontalFacingPagesLayout extends PdfPageLayoutStrategy {
  const HorizontalFacingPagesLayout({this.margin = 8.0, this.coverPage = true});

  /// Gap around the pages and between the two pages of a spread.
  final double margin;

  /// Whether the first page is shown alone.
  final bool coverPage;

  @override
  PdfPageLayout resolve(PdfPageLayoutContext context) {
    final pages = context.pages;
    final viewport = context.viewport;
    if (pages.isEmpty) return PdfPageLayout(pageLayouts: const [], documentSize: Size.zero, margin: margin);

    final hasViewport = viewport.width > 0 && viewport.height > 0;
    final pairs = !hasViewport || viewport.width >= viewport.height;
    final spreads = <PdfPageRange>[];
    var i = 0;
    if (coverPage || !pairs) {
      spreads.add(const PdfPageRange.single(1));
      i = 1;
    }
    for (; i < pages.length; i += pairs ? 2 : 1) {
      spreads.add(PdfPageRange(i + 1, pairs ? min(i + 2, pages.length) : i + 1));
    }

    final availWidth = viewport.width - margin * 2;
    final availHeight = viewport.height - margin * 2;
    final fits = hasViewport && availWidth > margin && availHeight > 0;

    // Scale every page to its share of the view (a page alone takes the
    // whole width); without a view, pages keep their native size.
    final sizes = List<Size>.filled(pages.length, Size.zero);
    for (final spread in spreads) {
      final share = spread.length == 1 ? availWidth : (availWidth - margin) / 2;
      for (final n in spread.pageNumbers) {
        final page = pages[n - 1];
        final scale = fits ? min(share / page.width, availHeight / page.height) : 1.0;
        sizes[n - 1] = Size(page.width * scale, page.height * scale);
      }
    }

    double spreadWidth(PdfPageRange s) =>
        s.pageNumbers.fold(0.0, (w, n) => w + sizes[n - 1].width) + margin * (s.length - 1);
    final tallest = sizes.fold(0.0, (h, s) => max(h, s.height));
    final height = fits ? viewport.height : tallest + margin * 2;

    final rects = List<Rect>.filled(pages.length, Rect.zero);
    var x = 0.0;
    for (final spread in spreads) {
      final width = spreadWidth(spread);
      final slot = context.paged && fits ? max(width + margin * 2, viewport.width) : width + margin * 2;
      var left = x + (slot - width) / 2;
      for (final n in spread.pageNumbers) {
        final size = sizes[n - 1];
        rects[n - 1] = Rect.fromLTWH(left, (height - size.height) / 2, size.width, size.height);
        left += size.width + margin;
      }
      x += slot;
    }

    return PdfPageLayout(
      pageLayouts: rects,
      documentSize: Size(x, height),
      margin: margin,
      fitMode: PdfFitMode.fit,
      primaryAxis: Axis.horizontal,
      spreads: spreads,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HorizontalFacingPagesLayout && other.margin == margin && other.coverPage == coverPage;

  @override
  int get hashCode => Object.hash(margin, coverPage);
}
