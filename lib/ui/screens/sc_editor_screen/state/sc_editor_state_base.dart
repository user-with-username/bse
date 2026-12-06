part of '../sc_editor_screen.dart';

abstract class _ScEditorScreenStateBase extends BaseEditorState<ScEditorScreen>
    with
        _ScEditorStateFieldsMixin,
        _ScEditorCoreActionsContract,
        _ScEditorPanelsTimelineContract,
        _ScEditorAnimationActionsContract,
        _ScEditorAnimationUiApiContract,
        _ScEditorStageUiApiContract,
        _ScEditorTimelineUiApiContract {
  Future<void> _handleSystemBack();

  Future<void> _requestEditorClose();

  void _clearLayerMultiSelection();

  Future<void> _deleteMultiSelectedLayers();

  Future<void> _reorderLayerSelectionBefore(
    Set<int> sourceIndices,
    int targetIndex,
  );

  String _symbolTypeLabel(ScSymbolInfo symbol) {
    switch (symbol.kind) {
      case 0:
        return tr('sc_shapeType');
      case 1:
        return tr('sc_movieClipType');
      case 2:
        return tr('sc_textFieldType');
      case 3:
        switch (symbol.modifierType) {
          case 38:
            return tr('sc_maskModifierType');
          case 39:
            return tr('sc_maskedModifierType');
          case 40:
            return tr('sc_unmaskedModifierType');
          default:
            return tr('sc_movieClipModifierType');
        }
      default:
        return tr('sc_unknownObjectType');
    }
  }

  IconData _symbolTypeIcon(ScSymbolInfo symbol) {
    switch (symbol.kind) {
      case 0:
        return Icons.image_outlined;
      case 1:
        return Icons.movie_outlined;
      case 2:
        return Icons.text_fields_rounded;
      case 3:
        return Icons.layers_outlined;
      default:
        return Icons.help_outline_rounded;
    }
  }
}
