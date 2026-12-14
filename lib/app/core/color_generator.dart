// lib/app/core/helpers/color_generator.dart
import 'dart:math';
import 'package:flutter/material.dart';

class ColorGenerator {
  static final Random _random = Random();

  // Vibrant, saturated colors that look good as card backgrounds
  static final List<Color> _colorPalette = [
    Color(0xffFFD7FD),
    Color(0xffddecff),
    Color(0xffEDD9FF),
    Color(0xffFFE5D9),
    Color(0xffCFFEEC),
  ];

  // Darker versions for text/icons on light backgrounds
  static final List<Color> _darkColorPalette = [
    Color.fromRGBO(255, 1, 216, 1),
    Color.fromRGBO(21, 112, 239, 1),
    Color.fromRGBO(166, 100, 255, 1),
    Color.fromRGBO(251, 91, 15, 1),
    Color.fromRGBO(0, 167, 99, 1),
  ];

  /// Generate a random color from the palette
  static Color getRandomColor() {
    return _colorPalette[_random.nextInt(_colorPalette.length)];
  }

  /// Generate a list of random colors
  static List<Color> getRandomColors(int count) {
    final colors = <Color>[];
    final usedIndices = <int>{};

    while (colors.length < count) {
      final index = _random.nextInt(_colorPalette.length);
      if (!usedIndices.contains(index) ||
          usedIndices.length >= _colorPalette.length) {
        usedIndices.add(index);
        colors.add(_colorPalette[index]);
      }
    }

    return colors;
  }

  /// Get a contrasting dark color for the given light color
  static Color getDarkContrast(Color lightColor) {
    final index = _colorPalette.indexOf(lightColor);
    if (index >= 0 && index < _darkColorPalette.length) {
      return _darkColorPalette[index];
    }
    // Fallback: darken the color
    return Color.lerp(lightColor, Colors.black, 0.3)!;
  }

  /// Get color based on index (deterministic)
  static Color getColorByIndex(int index) {
    return _colorPalette[index % _colorPalette.length];
  }

  /// Get dark contrast by index
  static Color getDarkContrastByIndex(int index) {
    return _darkColorPalette[index % _darkColorPalette.length];
  }
}
