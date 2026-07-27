import 'package:bse/core/models/search_result.dart';
import 'package:flutter/foundation.dart';

class CsvSearchController extends ChangeNotifier {
  final List<SearchResult> _results = [];
  int _currentIndex = -1;
  String _currentQuery = '';

  List<SearchResult> get results => _results;
  int get currentIndex => _currentIndex;
  String get currentQuery => _currentQuery;
  bool get hasResults => _results.isNotEmpty;

  void performSearch(
    String query,
    List<List<String>> visibleData,
    List<int> columnOrder,
  ) {
    _results.clear();
    _currentQuery = query.trim().toLowerCase();
    _currentIndex = -1;

    if (_currentQuery.isEmpty) {
      notifyListeners();
      return;
    }

    for (int r = 0; r < visibleData.length; r++) {
      for (
        int displayColIdx = 0;
        displayColIdx < columnOrder.length;
        displayColIdx++
      ) {
        final rawColIdx = columnOrder[displayColIdx];
        if (rawColIdx < visibleData[r].length) {
          final cellText = visibleData[r][rawColIdx];
          if (cellText.toLowerCase().contains(_currentQuery)) {
            _results.add(
              SearchResult(
                visibleRowIndex: r,
                columnIndex: rawColIdx,
                text: cellText,
              ),
            );
          }
        }
      }
    }

    if (_results.isNotEmpty) {
      _currentIndex = 0;
    }
    notifyListeners();
  }

  void next() {
    if (_results.isEmpty) return;
    _currentIndex = (_currentIndex + 1) % _results.length;
    notifyListeners();
  }

  void previous() {
    if (_results.isEmpty) return;
    _currentIndex = (_currentIndex - 1 + _results.length) % _results.length;
    notifyListeners();
  }

  void clear() {
    _results.clear();
    _currentIndex = -1;
    _currentQuery = '';
    notifyListeners();
  }
}
