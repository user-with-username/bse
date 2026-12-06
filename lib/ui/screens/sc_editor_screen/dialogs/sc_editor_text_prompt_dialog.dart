part of '../sc_editor_screen.dart';

class _ScTextPromptDialog extends StatefulWidget {
  final AppTheme theme;
  final String title;
  final String hint;
  final String initialText;
  final String cancelLabel;
  final String confirmLabel;

  const _ScTextPromptDialog({
    required this.theme,
    required this.title,
    required this.hint,
    required this.initialText,
    required this.cancelLabel,
    required this.confirmLabel,
  });

  @override
  State<_ScTextPromptDialog> createState() => _ScTextPromptDialogState();
}

class _ScTextPromptDialogState extends State<_ScTextPromptDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: widget.theme.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: widget.theme.border),
    ),
    title: Text(
      widget.title,
      style: TextStyle(
        color: widget.theme.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLength: 255,
      textInputAction: TextInputAction.done,
      style: TextStyle(color: widget.theme.textPrimary),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: TextStyle(color: widget.theme.textSecondary),
        counterStyle: TextStyle(color: widget.theme.textSecondary),
        filled: true,
        fillColor: widget.theme.bg,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(color: widget.theme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(color: widget.theme.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(color: widget.theme.textSecondary),
        ),
      ),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        style: TextButton.styleFrom(
          foregroundColor: widget.theme.textSecondary,
        ),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(widget.cancelLabel),
      ),
      TextButton(
        style: TextButton.styleFrom(foregroundColor: widget.theme.textPrimary),
        onPressed: _submit,
        child: Text(widget.confirmLabel),
      ),
    ],
  );
}
