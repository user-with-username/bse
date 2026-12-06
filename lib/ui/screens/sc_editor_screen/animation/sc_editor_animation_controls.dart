part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationControlsMixin on _ScEditorScreenStateBase {
  @override
  Widget _animationTinyChoice({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? widget.theme.textPrimary.withValues(alpha: 0.10)
              : Colors.transparent,
          border: Border.all(
            color: selected
                ? widget.theme.textPrimary.withValues(alpha: 0.65)
                : widget.theme.border,
          ),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: selected
                    ? widget.theme.textPrimary
                    : widget.theme.textSecondary,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: selected
                    ? widget.theme.textPrimary
                    : widget.theme.textSecondary,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget _animationPropertyToggle(
    String label,
    bool value,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              value
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              size: 14,
              color: value
                  ? widget.theme.textPrimary
                  : widget.theme.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: value
                    ? widget.theme.textPrimary
                    : widget.theme.textSecondary,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget _animationSectionLabel(String text) => Text(
    text.toUpperCase(),
    style: TextStyle(
      color: widget.theme.textSecondary,
      fontSize: 9,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.7,
    ),
  );
}
