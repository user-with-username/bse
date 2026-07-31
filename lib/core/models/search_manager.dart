import 'package:flutter/material.dart';

class SearchManager {
  bool isSearching = false;
  String searchQuery = '';
  late TextEditingController searchController;
  late FocusNode searchFocusNode;

  SearchManager() {
    searchController = TextEditingController();
    searchFocusNode = FocusNode();
  }

  void toggleSearch() {
    isSearching = !isSearching;
    if (!isSearching) {
      searchQuery = '';
      searchController.clear();
    } else {
      searchController.clear();
      searchQuery = '';
    }
  }

  void updateSearch(String value) {
    searchQuery = value;
  }

  void dispose() {
    searchController.dispose();
    searchFocusNode.dispose();
  }
}
