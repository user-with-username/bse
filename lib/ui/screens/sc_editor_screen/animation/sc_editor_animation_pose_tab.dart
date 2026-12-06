part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationPoseTabMixin on _ScEditorScreenStateBase {
  Widget _animationPoseQuickButton(
    String label,
    VoidCallback onTap, {
    IconData? icon,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon ?? Icons.tune_rounded, size: 13),
      label: Text(label, style: const TextStyle(fontSize: 10)),
      style: OutlinedButton.styleFrom(
        foregroundColor: widget.theme.textPrimary,
        side: BorderSide(color: widget.theme.border),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ),
    );
  }

  @override
  Widget _buildAnimationPoseTab(ScFlashDocument document, int selectedLayer) {
    final transform = _transform;
    final visible = document.isLayerVisible(
      _clipIndex,
      _frameIndex,
      selectedLayer,
    );
    if (!visible || transform == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                'sc_animationPoseAtFrame',
                args: [(_frameIndex + 1).toString()],
              ),
              style: TextStyle(
                color: widget.theme.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('sc_layerHiddenOnFrame'),
              style: TextStyle(color: widget.theme.textSecondary, fontSize: 11),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () {
                  final clip = _clipIndex;
                  final frame = _frameIndex;
                  final before = _captureLayerSnapshot(
                    document,
                    clip,
                    frame,
                    selectedLayer,
                  );
                  _ensureLayerVisibleAtFrame(selectedLayer, frame);
                  final after = _captureLayerSnapshot(
                    document,
                    clip,
                    frame,
                    selectedLayer,
                  );
                  _pushEditorHistory(
                    tr('sc_changeVisibility'),
                    undo: () => _applyLayerSnapshot(
                      document,
                      clip,
                      frame,
                      selectedLayer,
                      before,
                    ),
                    redo: () => _applyLayerSnapshot(
                      document,
                      clip,
                      frame,
                      selectedLayer,
                      after,
                    ),
                  );
                  setState(() {
                    _transform = document.layerTransform(
                      _clipIndex,
                      _frameIndex,
                      selectedLayer,
                    );
                    _alpha =
                        document.layerAlpha(
                          _clipIndex,
                          _frameIndex,
                          selectedLayer,
                        ) ??
                        100.0;
                  });
                  unawaited(_renderStage(maxDimension: 2048));
                },
                icon: const Icon(Icons.visibility, size: 15),
                label: Text(tr('sc_animationShowLayerHere')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: widget.theme.textPrimary,
                  side: BorderSide(color: widget.theme.border),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(
                    'sc_animationPoseAtFrame',
                    args: [(_frameIndex + 1).toString()],
                  ),
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$_fps ${tr('sc_fpsSuffix')}',
                style: TextStyle(
                  color: widget.theme.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _numberField(
                'X',
                transform.x,
                (value) => _updatePosition(x: value),
              ),
              _numberField(
                'Y',
                transform.y,
                (value) => _updatePosition(y: value),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              _numberField(
                tr('sc_scaleX'),
                transform.scaleX,
                (value) => _updateScaleRotation(scaleX: value),
              ),
              _numberField(
                tr('sc_scaleY'),
                transform.scaleY,
                (value) => _updateScaleRotation(scaleY: value),
              ),
              _numberField(
                tr('sc_rotation'),
                transform.rotation,
                (value) => _updateScaleRotation(rotation: value),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              _numberField(tr('sc_shear'), transform.shear, _updateShear),
              _numberField(tr('sc_alphaPercent'), _alpha, _updateAlpha),
            ],
          ),
          const SizedBox(height: 8),
          _animationSectionLabel(tr('sc_animationQuickPoseTools')),
          const SizedBox(height: 5),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _animationPoseQuickButton(
                tr('sc_animationSquashPreset'),
                () => _applyAnimationScalePreset(1.18, 0.82),
                icon: Icons.compress,
              ),
              _animationPoseQuickButton(
                tr('sc_animationStretchPreset'),
                () => _applyAnimationScalePreset(0.82, 1.18),
                icon: Icons.open_in_full,
              ),
              _animationPoseQuickButton(
                tr('sc_animationFlipX'),
                () => _applyAnimationScalePreset(-1, 1),
                icon: Icons.flip,
              ),
              _animationPoseQuickButton(
                tr('sc_animationFlipY'),
                () => _applyAnimationScalePreset(1, -1),
                icon: Icons.flip_camera_android,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr('sc_animationPoseEditHint'),
            style: TextStyle(
              color: widget.theme.textSecondary,
              fontSize: 9,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
