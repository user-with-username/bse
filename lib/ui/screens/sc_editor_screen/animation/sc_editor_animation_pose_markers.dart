part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationPoseMarkersMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildAnimationPoseButton({required bool start}) {
    final frame = start ? _animationStartFrame : _animationEndFrame;
    final setLabel = start ? tr('sc_tweenStartShort') : tr('sc_tweenEndShort');
    return Expanded(
      child: InkWell(
        onTap: () => _setAnimationPose(start: start),
        borderRadius: BorderRadius.circular(7),
        child: Container(
          height: 29,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: frame == _frameIndex
                ? widget.theme.textPrimary.withValues(alpha: 0.10)
                : widget.theme.bg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: frame != null
                  ? widget.theme.textPrimary.withValues(alpha: 0.55)
                  : widget.theme.border,
            ),
          ),
          child: Row(
            children: [
              Text(
                setLabel,
                style: TextStyle(
                  color: widget.theme.textSecondary,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                frame == null ? '—' : '${frame + 1}',
                style: TextStyle(
                  color: widget.theme.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.my_location,
                size: 11,
                color: widget.theme.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget _animationTrackMarker(bool active, {bool tweenFill = false}) => Center(
    child: tweenFill
        ? Container(
            width: 30,
            height: 4,
            decoration: BoxDecoration(
              color: _animationAccent,
              borderRadius: BorderRadius.circular(3),
            ),
          )
        : active
        ? Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: _animationAccent,
              shape: BoxShape.circle,
              border: Border.all(color: widget.theme.surface, width: 1.2),
            ),
          )
        : const SizedBox.shrink(),
  );
}
