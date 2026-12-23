import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the fonts the app is drawn with on Android. The letters of the test's
/// own font are far wider, so with it nothing can be said about what fits.
Future<void> loadRealFonts() async {
  final roboto =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts/Roboto';
  final fonts = {
    'Roboto': ['$roboto-Regular.ttf', '$roboto-Medium.ttf', '$roboto-Bold.ttf'],
    'Nunito': ['assets/fonts/Nunito-ExtraBold.ttf'],
  };
  for (final MapEntry(key: family, value: files) in fonts.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(file).readAsBytesSync())),
      );
    }
    await loader.load();
  }
}
