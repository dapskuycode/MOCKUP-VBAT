import 'dart:io';
import 'package:pdfrx_engine/pdfrx_engine.dart';

Future<void> main() async {
  await pdfrxInitialize();
  final document = await PdfDocument.openData(
    File('test/fixtures/b08-reader.pdf').readAsBytesSync(),
    sourceName: 'b08-host-fixture',
  );
  try {
    if (document.pages.length != 2) throw StateError('Expected two pages');
    final rendered = await document.pages.first.render(
      width: 150,
      height: 200,
      fullWidth: 150,
      fullHeight: 200,
    );
    if (rendered == null || rendered.pixels.isEmpty) {
      throw StateError('PDFium did not render the page');
    }
    rendered.dispose();
    stdout.writeln(
      'B08 PDFium fixture: 2 pages, first page rendered successfully.',
    );
  } finally {
    await document.dispose();
  }
}
