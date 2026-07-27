import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../state/csv_search_controller.dart';

class CsvEditorTopBar extends StatelessWidget {
  final String fileName;
  final bool isLoading;
  final int visibleRowCount;
  final int selectedCellCount;
  final bool isSearchFieldVisible;
  final TextEditingController searchTextController;
  final FocusNode searchFocusNode;
  final CsvSearchController searchController;
  final AppTheme theme;
  final AppLanguage language;

  final ValueChanged<String> onSearchChanged;
  final ValueChanged<bool> onToggleSearch;
  final VoidCallback onSave;
  final VoidCallback onShowColumnSettings;
  final VoidCallback onClose;

  const CsvEditorTopBar({
    super.key,
    required this.fileName,
    required this.isLoading,
    required this.visibleRowCount,
    required this.selectedCellCount,
    required this.isSearchFieldVisible,
    required this.searchTextController,
    required this.searchFocusNode,
    required this.searchController,
    required this.theme,
    required this.language,
    required this.onSearchChanged,
    required this.onToggleSearch,
    required this.onSave,
    required this.onShowColumnSettings,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: isSearchFieldVisible ? 0.0 : 1.0,
              child: _TitleAndCount(
                fileName: fileName,
                isLoading: isLoading,
                visibleRowCount: visibleRowCount,
                selectedCellCount: selectedCellCount,
                theme: theme,
                language: language,
              ),
            ),
          ),
          Positioned(
            right: 132,
            child: IgnorePointer(
              ignoring: !isSearchFieldVisible,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: isSearchFieldVisible ? 1.0 : 0.0,
                child: _SearchField(
                  controller: searchTextController,
                  focusNode: searchFocusNode,
                  searchController: searchController,
                  theme: theme,
                  language: language,
                  onChanged: onSearchChanged,
                ),
              ),
            ),
          ),
          if (!isSearchFieldVisible)
            Positioned(
              right: 132,
              child: IconButton(
                icon: Icon(Icons.search, size: 24, color: theme.textSecondary),
                onPressed: isLoading ? null : () => onToggleSearch(true),
              ),
            ),
          Positioned(
            right: 88,
            child: IconButton(
              icon: Icon(
                Icons.save_outlined,
                size: 24,
                color: theme.textSecondary,
              ),
              onPressed: isLoading ? null : onSave,
              tooltip: AppStrings.get('csv_saveTooltip', language),
            ),
          ),
          Positioned(
            right: 44,
            child: IconButton(
              icon: Icon(
                Icons.view_column_rounded,
                size: 24,
                color: theme.textSecondary,
              ),
              onPressed: isLoading ? null : onShowColumnSettings,
            ),
          ),
          Positioned(
            right: 0,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) {
                return RotationTransition(
                  turns: animation,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: isSearchFieldVisible
                  ? IconButton(
                      key: const ValueKey('close_search_mode'),
                      icon: Icon(
                        Icons.clear,
                        size: 24,
                        color: theme.textSecondary,
                      ),
                      onPressed: () => onToggleSearch(false),
                    )
                  : IconButton(
                      key: const ValueKey('close_screen_mode'),
                      icon: Icon(
                        Icons.close,
                        size: 24,
                        color: theme.textPrimary,
                      ),
                      onPressed: onClose,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleAndCount extends StatelessWidget {
  final String fileName;
  final bool isLoading;
  final int visibleRowCount;
  final int selectedCellCount;
  final AppTheme theme;
  final AppLanguage language;

  const _TitleAndCount({
    required this.fileName,
    required this.isLoading,
    required this.visibleRowCount,
    required this.selectedCellCount,
    required this.theme,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: math.max(10.0, MediaQuery.of(context).size.width - 230),
          child: Text(
            fileName,
            style: TextStyle(
              fontSize: 18,
              letterSpacing: 1,
              fontWeight: FontWeight.w400,
              color: theme.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Text(
              isLoading
                  ? AppStrings.get('csv_loading', language)
                  : AppStrings.get(
                      'csv_rowsCount',
                      language,
                      args: ['$visibleRowCount'],
                    ),
              style: TextStyle(color: theme.textSecondary, fontSize: 11),
            ),
            if (selectedCellCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                width: 3,
                height: 3,
                decoration: BoxDecoration(
                  color: theme.textSecondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppStrings.get(
                  'csv_selected',
                  language,
                  args: ['$selectedCellCount'],
                ),
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final CsvSearchController searchController;
  final AppTheme theme;
  final AppLanguage language;
  final ValueChanged<String> onChanged;

  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.searchController,
    required this.theme,
    required this.language,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: math.max(10.0, MediaQuery.of(context).size.width - 230),
      constraints: const BoxConstraints(maxWidth: 200),
      height: 40,
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Icon(Icons.search, size: 18, color: theme.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 13,
                fontFamily: 'monospace',
              ),
              decoration: InputDecoration(
                hintText: AppStrings.get('csv_searchHint', language),
                hintStyle: TextStyle(color: theme.textSecondary, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: onChanged,
            ),
          ),
          if (searchController.hasResults) ...[
            Text(
              '${searchController.currentIndex + 1}/${searchController.results.length}',
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 11,
                fontFamily: 'monospace',
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.keyboard_arrow_up,
                color: theme.textSecondary,
                size: 20,
              ),
              onPressed: searchController.previous,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            IconButton(
              icon: Icon(
                Icons.keyboard_arrow_down,
                color: theme.textSecondary,
                size: 20,
              ),
              onPressed: searchController.next,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ],
      ),
    );
  }
}
