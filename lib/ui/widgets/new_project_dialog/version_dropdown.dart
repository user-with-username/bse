import 'package:flutter/material.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';

class VersionDropdown extends StatefulWidget {
  final AppTheme theme;
  final AppLanguage language;
  final List<String> versions;
  final String selectedVersion;
  final bool isLoadingVersions;
  final bool isEnabled;
  final ValueChanged<String> onChanged;

  const VersionDropdown({
    super.key,
    required this.theme,
    required this.language,
    required this.versions,
    required this.selectedVersion,
    required this.isLoadingVersions,
    required this.isEnabled,
    required this.onChanged,
  });

  @override
  State<VersionDropdown> createState() => VersionDropdownState();
}

class VersionDropdownState extends State<VersionDropdown> {
  bool _isOpen = false;
  late String _currentVersion;

  @override
  void initState() {
    super.initState();
    _currentVersion = widget.selectedVersion;
  }

  @override
  void didUpdateWidget(covariant VersionDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedVersion != widget.selectedVersion) {
      _currentVersion = widget.selectedVersion;
    }
  }

  /// Публичный метод для закрытия списков из внешних виджетов
  void closeDropdown() {
    if (_isOpen) setState(() => _isOpen = false);
  }

  void _toggleDropdown() {
    if (!widget.isEnabled) return;
    FocusScope.of(context).unfocus();
    setState(() => _isOpen = !_isOpen);
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: _toggleDropdown,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: widget.theme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isOpen
                      ? widget.theme.textPrimary
                      : widget.theme.border,
                  width: _isOpen ? 2 : 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.get('gameVersion', widget.language),
                        style: TextStyle(
                          color: widget.theme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _currentVersion,
                        style: TextStyle(
                          color: widget.theme.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  _buildTrailingIcon(),
                ],
              ),
            ),
          ),
          _buildDropdownList(),
        ],
      ),
    );
  }

  Widget _buildTrailingIcon() {
    if (widget.isLoadingVersions) {
      return SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: widget.theme.textSecondary,
        ),
      );
    }
    return Icon(
      _isOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down,
      color: widget.theme.textPrimary,
    );
  }

  Widget _buildDropdownList() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeInOut,
      height: _isOpen ? 180 : 0,
      margin: EdgeInsets.only(top: _isOpen ? 6 : 0),
      decoration: BoxDecoration(
        color: widget.theme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isOpen ? widget.theme.border : Colors.transparent,
        ),
        boxShadow: _isOpen
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: widget.versions.length,
          itemBuilder: (context, index) {
            final version = widget.versions[index];
            final isSelected = version == _currentVersion;

            return InkWell(
              onTap: () {
                setState(() {
                  _currentVersion = version;
                  _isOpen = false;
                });
                widget.onChanged(version);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                color: isSelected
                    ? widget.theme.textPrimary.withValues(alpha: 0.1)
                    : Colors.transparent,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      version,
                      style: TextStyle(
                        color: widget.theme.textPrimary,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check,
                        size: 18,
                        color: widget.theme.textPrimary,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
