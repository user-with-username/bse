part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationTrackControlsMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildAnimationTrackControls(
    ScFlashDocument document,
    int selectedLayer,
  ) {
    final start = _animationStartFrame;
    final end = _animationEndFrame;
    final validRange =
        start != null &&
        end != null &&
        start < end &&
        start >= 0 &&
        end < _frameCount &&
        document.isLayerVisible(_clipIndex, start, selectedLayer) &&
        document.isLayerVisible(_clipIndex, end, selectedLayer);
    final from = validRange
        ? document.layerTransform(_clipIndex, start, selectedLayer)
        : null;
    final to = validRange
        ? document.layerTransform(_clipIndex, end, selectedLayer)
        : null;
    final fromAlpha = validRange
        ? document.layerAlpha(_clipIndex, start, selectedLayer) ?? 100.0
        : 100.0;
    final toAlpha = validRange
        ? document.layerAlpha(_clipIndex, end, selectedLayer) ?? 100.0
        : 100.0;
    final hasChanges =
        from != null &&
        to != null &&
        _animationHasSelectedChanges(
          from,
          to,
          fromAlpha,
          toAlpha,
          x: _animationIncludeX,
          y: _animationIncludeY,
          rotation: _animationIncludeRotation,
          scaleX: _animationIncludeScaleX,
          scaleY: _animationIncludeScaleY,
          shear: _animationIncludeShear,
          alpha: _animationIncludeAlpha,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildAnimationPoseButton(start: true),
            const SizedBox(width: 6),
            _buildAnimationPoseButton(start: false),
            const SizedBox(width: 6),
            Text(
              '${_frameIndex + 1}/$_frameCount',
              style: TextStyle(
                color: widget.theme.textSecondary,
                fontSize: 9,
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
            ),
            IconButton(
              tooltip: tr('sc_animationFrameActions'),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 30, height: 28),
              onPressed: () => unawaited(_showFrameActions(_frameIndex)),
              icon: Icon(
                Icons.more_horiz,
                size: 17,
                color: widget.theme.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _buildAnimationFrameTracks(document, selectedLayer),
        const SizedBox(height: 3),
        Text(
          tr('sc_animationTimelineHint'),
          style: TextStyle(
            color: widget.theme.textSecondary,
            fontSize: 10,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: _animationAccent,
                shape: BoxShape.circle,
                border: Border.all(color: widget.theme.surface, width: 1.2),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              tr('sc_animationKeyframeLegend'),
              style: TextStyle(color: widget.theme.textSecondary, fontSize: 9),
            ),
            const SizedBox(width: 12),
            Container(
              width: 20,
              height: 4,
              decoration: BoxDecoration(
                color: widget.theme.textSecondary,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              tr('sc_animationTweenSpanLegend'),
              style: TextStyle(color: widget.theme.textSecondary, fontSize: 9),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            _animationTinyChoice(
              label: tr('sc_tweenClassic'),
              selected: _animationTweenKind == 'classic',
              onTap: () => setState(() => _animationTweenKind = 'classic'),
            ),
            const SizedBox(width: 5),
            _animationTinyChoice(
              label: tr('sc_tweenMotion'),
              selected: _animationTweenKind == 'motion',
              onTap: () => setState(() => _animationTweenKind = 'motion'),
            ),
            const Spacer(),
            DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _animationEase,
                isDense: true,
                dropdownColor: widget.theme.surface,
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 10),
                icon: Icon(
                  Icons.expand_more,
                  size: 14,
                  color: widget.theme.textSecondary,
                ),
                items: <DropdownMenuItem<String>>[
                  DropdownMenuItem(
                    value: 'linear',
                    child: Text(tr('sc_tweenLinear')),
                  ),
                  DropdownMenuItem(
                    value: 'classic',
                    child: Text(tr('sc_tweenEaseClassic')),
                  ),
                  DropdownMenuItem(
                    value: 'in',
                    child: Text(tr('sc_tweenEaseIn')),
                  ),
                  DropdownMenuItem(
                    value: 'out',
                    child: Text(tr('sc_tweenEaseOut')),
                  ),
                  DropdownMenuItem(
                    value: 'inOut',
                    child: Text(tr('sc_tweenEaseInOut')),
                  ),
                  DropdownMenuItem(
                    value: 'back',
                    child: Text(tr('sc_animationEaseBack')),
                  ),
                  DropdownMenuItem(
                    value: 'bounce',
                    child: Text(tr('sc_animationEaseBounce')),
                  ),
                  DropdownMenuItem(
                    value: 'elastic',
                    child: Text(tr('sc_animationEaseElastic')),
                  ),
                  DropdownMenuItem(
                    value: 'custom',
                    child: Text(tr('sc_tweenEaseCustom')),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _animationEase = value);
                },
              ),
            ),
            IconButton(
              tooltip: tr('sc_animationAdvanced'),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              onPressed: () => setState(
                () => _animationAdvancedOpen = !_animationAdvancedOpen,
              ),
              icon: Icon(
                _animationAdvancedOpen
                    ? Icons.tune_rounded
                    : Icons.tune_outlined,
                size: 15,
                color: widget.theme.textSecondary,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 1, bottom: 3),
          child: Text(
            tr(
              _animationTweenKind == 'motion'
                  ? 'sc_animationMotionHint'
                  : 'sc_animationClassicHint',
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: widget.theme.textSecondary,
              fontSize: 10,
              height: 1.15,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _animationPropertyToggle(
                tr('sc_animationX'),
                _animationIncludeX,
                () => setState(() => _animationIncludeX = !_animationIncludeX),
              ),
              _animationPropertyToggle(
                tr('sc_animationY'),
                _animationIncludeY,
                () => setState(() => _animationIncludeY = !_animationIncludeY),
              ),
              _animationPropertyToggle(
                tr('sc_animationRotation'),
                _animationIncludeRotation,
                () => setState(
                  () => _animationIncludeRotation = !_animationIncludeRotation,
                ),
              ),
              _animationPropertyToggle(
                tr('sc_animationScaleX'),
                _animationIncludeScaleX,
                () => setState(
                  () => _animationIncludeScaleX = !_animationIncludeScaleX,
                ),
              ),
              _animationPropertyToggle(
                tr('sc_animationScaleY'),
                _animationIncludeScaleY,
                () => setState(
                  () => _animationIncludeScaleY = !_animationIncludeScaleY,
                ),
              ),
              _animationPropertyToggle(
                tr('sc_shear'),
                _animationIncludeShear,
                () => setState(
                  () => _animationIncludeShear = !_animationIncludeShear,
                ),
              ),
              _animationPropertyToggle(
                tr('sc_animationOpacity'),
                _animationIncludeAlpha,
                () => setState(
                  () => _animationIncludeAlpha = !_animationIncludeAlpha,
                ),
              ),
            ],
          ),
        ),
        if (_animationEase == 'custom') ...[
          const SizedBox(height: 5),
          _buildCustomEaseEditor(),
        ],
        if (_animationTweenKind == 'motion') ...[
          const SizedBox(height: 6),
          _buildMotionPathEditor(),
        ],
        if (_animationAdvancedOpen) ...[
          Row(
            children: [
              _animationSectionLabel(tr('sc_tweenRotation')),
              const Spacer(),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _animationRotationMode,
                  isDense: true,
                  dropdownColor: widget.theme.surface,
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 9,
                  ),
                  items: <DropdownMenuItem<String>>[
                    DropdownMenuItem(
                      value: 'auto',
                      child: Text(tr('sc_tweenRotateAuto')),
                    ),
                    DropdownMenuItem(
                      value: 'cw',
                      child: Text(tr('sc_tweenRotateCW')),
                    ),
                    DropdownMenuItem(
                      value: 'ccw',
                      child: Text(tr('sc_tweenRotateCCW')),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null)
                      setState(() => _animationRotationMode = value);
                  },
                ),
              ),
            ],
          ),
        ],
        if (start != null && end != null && start < end && !hasChanges)
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              tr('sc_animationNoChange'),
              style: TextStyle(color: widget.theme.textSecondary, fontSize: 9),
            ),
          ),
      ],
    );
  }
}
