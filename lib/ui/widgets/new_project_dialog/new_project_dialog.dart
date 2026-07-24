import 'package:flutter/material.dart';
import '../../../core/api/api_client.dart';
import '../../../core/constants/strings.dart';
import '../../../core/storage/workspace_manager.dart';
import '../../../core/theme/app_theme.dart';

import 'custom_text_field.dart';
import 'dialog_header.dart';
import 'submit_button.dart';
import 'version_dropdown.dart';

class NewProjectDialog extends StatefulWidget {
  final AppTheme theme;
  final AppLanguage language;
  final VoidCallback onProjectCreated;

  const NewProjectDialog({
    super.key,
    required this.theme,
    required this.language,
    required this.onProjectCreated,
  });

  @override
  State<NewProjectDialog> createState() => _NewProjectDialogState();
}

class _NewProjectDialogState extends State<NewProjectDialog> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _nameFocus = FocusNode();
  final _descFocus = FocusNode();

  final _dropdownKey = GlobalKey<VersionDropdownState>();

  late String _selectedVersion;
  List<String> _versions = [];

  bool _isLoadingVersions = true;
  bool _isLoading = false;

  String? _nameErrorText;
  String? _descErrorText;

  @override
  void initState() {
    super.initState();
    _selectedVersion = AppStrings.get("latestVersion", widget.language);
    _loadVersions();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _nameFocus.dispose();
    _descFocus.dispose();
    super.dispose();
  }

  Future<void> _loadVersions() async {
    final fetchedVersions = await ApiClient.fetchGameVersions();
    if (!mounted) return;

    setState(() {
      _versions = [
        AppStrings.get("latestVersion", widget.language),
        ...fetchedVersions,
      ];
      if (_versions.isNotEmpty && !_versions.contains(_selectedVersion)) {
        _selectedVersion = _versions.first;
      }
      _isLoadingVersions = false;
    });
  }

  Future<void> _createProject() async {
    final name = _nameController.text.trim();
    final description = _descController.text.trim();

    setState(() {
      _nameErrorText = name.isEmpty
          ? AppStrings.get('nameRequired', widget.language)
          : null;
      _descErrorText = description.isEmpty
          ? AppStrings.get('descriptionRequired', widget.language)
          : null;
    });

    if (_nameErrorText != null || _descErrorText != null) return;

    setState(() => _isLoading = true);

    try {
      // cringe goes here
      final latestKeyword = AppStrings.get("latestVersion", widget.language);
      String versionToSave = _selectedVersion;

      if (_selectedVersion == latestKeyword) {
        final actualApiVersions = _versions
            .where((v) => v != latestKeyword)
            .toList();
        versionToSave = actualApiVersions.isNotEmpty
            ? actualApiVersions.first
            : 'unknow version';
      }

      await WorkspaceManager.createProject(
        name,
        description: description,
        gameVersion: versionToSave,
      );

      if (!mounted) return;
      widget.onProjectCreated();
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.get('projectCreated', widget.language, args: [name]),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _nameErrorText = e.toString();
      });
    }
  }

  void _unfocusAll() {
    FocusScope.of(context).unfocus();
    _dropdownKey.currentState?.closeDropdown();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: widget.theme.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: GestureDetector(
        onTap: _unfocusAll,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DialogHeader(theme: widget.theme, language: widget.language),
                const Divider(height: 20),
                CustomTextField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  theme: widget.theme,
                  label: AppStrings.get('projectName', widget.language),
                  errorText: _nameErrorText,
                  isLoading: _isLoading,
                  textInputAction: TextInputAction.next,
                  onSubmitted: () => _descFocus.requestFocus(),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _descController,
                  focusNode: _descFocus,
                  theme: widget.theme,
                  label: AppStrings.get('projectDescription', widget.language),
                  errorText: _descErrorText,
                  isLoading: _isLoading,
                  maxLines: 2,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 16),
                VersionDropdown(
                  key: _dropdownKey,
                  theme: widget.theme,
                  language: widget.language,
                  versions: _versions,
                  selectedVersion: _selectedVersion,
                  isLoadingVersions: _isLoadingVersions,
                  isEnabled: !_isLoading,
                  onChanged: (version) => _selectedVersion = version,
                ),
                const SizedBox(height: 24),
                SubmitButton(
                  theme: widget.theme,
                  language: widget.language,
                  isLoading: _isLoading,
                  onPressed: _createProject,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
