import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the system share window with a picture of [card] and a text.
Future<bool> shareResult(GlobalKey card, String text) async {
  try {
    final boundary =
        card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        files: [
          XFile.fromData(bytes!.buffer.asUint8List(), mimeType: 'image/png'),
        ],
        fileNameOverrides: ['hill-race.png'],
      ),
    );
    return true;
  } catch (error) {
    debugPrint('share: $error');
    return false;
  }
}
