import 'package:flutter/material.dart';

class HighlightedTextBuilder {
  const HighlightedTextBuilder._();

  static TextSpan build({
    required String fullText,
    required String query,
    required bool isFocused,
    required TextStyle baseStyle,
    required Color focusedHighlightColor,
    required Color unfocusedHighlightColor,
    required Color focusedTextColor,
    required Color unfocusedTextColor,
  }) {
    if (query.isEmpty || !fullText.toLowerCase().contains(query)) {
      return TextSpan(text: fullText, style: baseStyle);
    }

    final List<TextSpan> spans = [];
    final String lowerFullText = fullText.toLowerCase();
    int start = 0;
    int index = lowerFullText.indexOf(query, start);

    final Color highlightBg = isFocused
        ? focusedHighlightColor
        : unfocusedHighlightColor;
    final Color highlightText = isFocused
        ? focusedTextColor
        : unfocusedTextColor;

    while (index != -1) {
      if (index > start) {
        spans.add(
          TextSpan(text: fullText.substring(start, index), style: baseStyle),
        );
      }
      spans.add(
        TextSpan(
          text: fullText.substring(index, index + query.length),
          style: baseStyle.copyWith(
            backgroundColor: highlightBg,
            color: highlightText,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      start = index + query.length;
      index = lowerFullText.indexOf(query, start);
    }

    if (start < fullText.length) {
      spans.add(TextSpan(text: fullText.substring(start), style: baseStyle));
    }

    return TextSpan(children: spans);
  }
}
