import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ngx_mobile/domain/models/app_settings.dart';
import 'package:ngx_mobile/features/viewer/pdf_page_modes.dart';
import 'package:pdfrx/pdfrx.dart';

class _Page extends Fake implements PdfPage {
  _Page(this.width, this.height);

  @override
  final double width;

  @override
  final double height;
}

List<PdfPage> _pages(int count) => [for (var i = 0; i < count; i++) _Page(600, 800)];

PdfPageLayout _resolve(int pages, Size viewport, {bool paged = true}) => const HorizontalFacingPagesLayout().resolve(
  PdfPageLayoutContext(pages: _pages(pages), viewport: viewport, paged: paged),
);

void main() {
  group('HorizontalFacingPagesLayout', () {
    const landscape = Size(1200, 800);

    test('shows the cover alone, then pairs of pages, turned sideways', () {
      final layout = _resolve(6, landscape);
      expect(layout.spreads.map((s) => s.label), ['1', '2-3', '4-5', '6']);
      expect(layout.effectivePrimaryAxis, Axis.horizontal);
      // Even pages on the left of the spine.
      expect(layout.pageLayouts[1].right, lessThan(layout.pageLayouts[2].left));
      expect(layout.pageLayouts[1].top, layout.pageLayouts[2].top);
    });

    test('every spread fits into the view and gets a view-wide slot', () {
      final layout = _resolve(5, landscape);
      expect(layout.documentSize.height, landscape.height);
      expect(layout.documentSize.width, landscape.width * layout.spreads.length);
      for (final (i, spread) in layout.spreads.indexed) {
        final slot = Rect.fromLTWH(landscape.width * i, 0, landscape.width, landscape.height);
        for (final n in spread.pageNumbers) {
          final page = layout.pageLayouts[n - 1];
          expect(slot.contains(page.topLeft) && slot.contains(page.bottomRight - const Offset(1e-6, 1e-6)), isTrue);
        }
      }
    });

    test('a portrait view shows one page at a time', () {
      final layout = _resolve(4, const Size(400, 800));
      expect(layout.spreads.map((s) => s.label), ['1', '2', '3', '4']);
      expect(layout.effectivePrimaryAxis, Axis.horizontal);
    });

    test('falls back to native sizes before the view size is known', () {
      final layout = _resolve(3, Size.zero);
      expect(layout.pageLayouts.first.size, const Size(600, 800));
    });

    test('is a value type, so the viewer relayouts only on real changes', () {
      expect(const HorizontalFacingPagesLayout(), const HorizontalFacingPagesLayout());
      expect(const HorizontalFacingPagesLayout(), isNot(const HorizontalFacingPagesLayout(coverPage: false)));
    });
  });

  test('page modes map to layouts and paging', () {
    expect(pdfPagingFor(PdfPageMode.continuous), isNull);
    expect(pdfPagingFor(PdfPageMode.single), isNotNull);
    expect(pdfPagingFor(PdfPageMode.facing), isNotNull);
    final single = pdfLayoutFor(PdfPageMode.single)
        .resolve(PdfPageLayoutContext(pages: _pages(3), viewport: const Size(400, 800), paged: true));
    expect(single.effectivePrimaryAxis, Axis.horizontal);
    expect(pdfLayoutFor(PdfPageMode.continuous), const SequentialPagesLayout());
  });
}
