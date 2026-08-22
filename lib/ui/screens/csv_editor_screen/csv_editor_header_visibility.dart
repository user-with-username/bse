import 'dart:async';

import 'package:flutter/material.dart';

class CsvHeaderVisibilityManager {
  bool isHeaderVisible = true;
  bool isScrolling = false;
  Timer? scrollTimer;
  final VoidCallback onStateChanged;

  CsvHeaderVisibilityManager({required this.onStateChanged});

  void onInteractionStart() {
    scrollTimer?.cancel();
    if (isHeaderVisible) {
      isHeaderVisible = false;
      isScrolling = true;
      onStateChanged();
    }
  }

  void onInteractionUpdate() {
    if (!isScrolling) {
      isScrolling = true;
      onStateChanged();
    }
  }

  void onInteractionEnd() {
    scrollTimer?.cancel();
    scrollTimer = Timer(const Duration(milliseconds: 100), () {
      isScrolling = false;
      isHeaderVisible = true;
      onStateChanged();
    });
  }

  void dispose() {
    scrollTimer?.cancel();
  }
}
