import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Cheap dominant-colour estimate: decodes a 24x24 thumbnail and averages pixels weighted by
/// saturation/brightness, then normalises lightness so the result works as a dark backdrop.
Future<Color?> dominantColor(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 24, targetHeight: 24);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
    frame.image.dispose();
    codec.dispose();
    if (data == null) return null;
    double r = 0, g = 0, b = 0, wsum = 0;
    for (var i = 0; i + 3 < data.lengthInBytes; i += 4) {
      final rr = data.getUint8(i), gg = data.getUint8(i + 1), bb = data.getUint8(i + 2);
      final mx = math.max(rr, math.max(gg, bb));
      final mn = math.min(rr, math.min(gg, bb));
      final sat = mx == 0 ? 0.0 : (mx - mn) / mx;
      final w = 0.05 + sat * sat * (mx / 255);
      r += rr * w;
      g += gg * w;
      b += bb * w;
      wsum += w;
    }
    if (wsum == 0) return null;
    final c = Color.fromARGB(255, (r / wsum).round(), (g / wsum).round(), (b / wsum).round());
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness(hsl.lightness.clamp(0.22, 0.45))
        .withSaturation((hsl.saturation * 1.1).clamp(0.25, 0.85))
        .toColor();
  } catch (_) {
    return null;
  }
}
