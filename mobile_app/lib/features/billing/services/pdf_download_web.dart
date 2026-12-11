import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

Future<void> downloadPdf(Uint8List bytes, String fileName) async {
  final blob = html.Blob([bytes], 'application/pdf');
  final objectUrl = html.Url.createObjectUrlFromBlob(blob);
  final link = html.AnchorElement(href: objectUrl)
    ..download = fileName
    ..style.display = 'none';

  html.document.body?.children.add(link);
  link.click();
  link.remove();

  Timer(
    const Duration(seconds: 1),
    () => html.Url.revokeObjectUrl(objectUrl),
  );
}
