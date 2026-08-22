import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class RowDiffViewWidget extends StatefulWidget {
  final String oldText;
  final String newText;
  final AppTheme theme;

  const RowDiffViewWidget({
    super.key,
    required this.oldText,
    required this.newText,
    required this.theme,
  });

  @override
  State<RowDiffViewWidget> createState() => _RowDiffViewWidgetState();
}

class _RowDiffViewWidgetState extends State<RowDiffViewWidget> {
  final ScrollController _leftScrollController = ScrollController();
  final ScrollController _rightScrollController = ScrollController();
  bool _isSyncingScroll = false;

  @override
  void initState() {
    super.initState();
    _leftScrollController.addListener(() {
      if (_isSyncingScroll) return;
      _isSyncingScroll = true;
      if (_rightScrollController.hasClients) {
        _rightScrollController.jumpTo(_leftScrollController.offset);
      }
      _isSyncingScroll = false;
    });

    _rightScrollController.addListener(() {
      if (_isSyncingScroll) return;
      _isSyncingScroll = true;
      if (_leftScrollController.hasClients) {
        _leftScrollController.jumpTo(_leftScrollController.offset);
      }
      _isSyncingScroll = false;
    });
  }

  @override
  void dispose() {
    _leftScrollController.dispose();
    _rightScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final oldLines = widget.oldText.split('\n');
    final newLines = widget.newText.split('\n');
    final maxLen = math.max(oldLines.length, newLines.length);

    return Row(
      children: [
        Expanded(
          child: _DiffColumn(
            controller: _leftScrollController,
            itemCount: maxLen,
            lineBuilder: (index) => oldLines[index],
            otherLineBuilder: (index) => newLines[index],
            oldLines: oldLines,
            newLines: newLines,
            theme: widget.theme,
            isOldSide: true,
          ),
        ),
        Container(width: 1, color: widget.theme.border),
        Expanded(
          child: _DiffColumn(
            controller: _rightScrollController,
            itemCount: maxLen,
            lineBuilder: (index) => newLines[index],
            otherLineBuilder: (index) => oldLines[index],
            oldLines: oldLines,
            newLines: newLines,
            theme: widget.theme,
            isOldSide: false,
          ),
        ),
      ],
    );
  }
}

class _DiffColumn extends StatelessWidget {
  final ScrollController controller;
  final int itemCount;
  final String Function(int index) lineBuilder;
  final String Function(int index) otherLineBuilder;
  final List<String> oldLines;
  final List<String> newLines;
  final AppTheme theme;
  final bool isOldSide;

  const _DiffColumn({
    required this.controller,
    required this.itemCount,
    required this.lineBuilder,
    required this.otherLineBuilder,
    required this.oldLines,
    required this.newLines,
    required this.theme,
    required this.isOldSide,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        final oldStr = index < oldLines.length ? oldLines[index] : '';
        final newStr = index < newLines.length ? newLines[index] : '';
        final isDifferent = oldStr != newStr;
        final text = isOldSide ? oldStr : newStr;

        final Color diffBg = isOldSide
            ? const Color(0xff3e1d1d)
            : const Color(0xff1b3a20);
        final Color diffText = isOldSide
            ? const Color(0xffff8a80)
            : const Color(0xffb9f6ca);

        return Container(
          color: isDifferent ? diffBg : Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              text,
              style: TextStyle(
                color: isDifferent ? diffText : theme.textSecondary,
                fontSize: 12,
                fontFamily: 'monospace',
              ),
            ),
          ),
        );
      },
    );
  }
}
