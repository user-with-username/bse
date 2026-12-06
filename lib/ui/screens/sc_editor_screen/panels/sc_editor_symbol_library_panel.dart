part of '../sc_editor_screen.dart';

mixin _ScEditorSymbolLibraryPanelMixin on _ScEditorScreenStateBase {
  @override
  Widget _compactCreateButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool enabled = true,
  }) => OutlinedButton.icon(
    onPressed: enabled ? onPressed : null,
    icon: Icon(icon, size: 15),
    label: Text(label, style: const TextStyle(fontSize: 10)),
    style: OutlinedButton.styleFrom(
      foregroundColor: widget.theme.textPrimary,
      side: BorderSide(color: widget.theme.border),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      minimumSize: const Size(0, 34),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    ),
  );

  @override
  Future<void> _showAddLayerSheet() async {
    if (_document == null) return;
    _toggleDockNavigationPanel('add');
  }

  void _showSymbolDetails(ScSymbolInfo symbol) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.theme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: widget.theme.border),
        ),
        title: Text(
          symbol.name,
          style: TextStyle(
            color: widget.theme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          '${_symbolTypeLabel(symbol)}  ·  ${tr('sc_id')} ${symbol.id}',
          style: TextStyle(color: widget.theme.textSecondary, fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              tr('sc_close'),
              style: TextStyle(color: widget.theme.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget _buildSymbolLibrary() {
    final document = _document;
    if (document == null) return const SizedBox.shrink();
    final librarySymbols = document.librarySymbols;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            tr('sc_symbolLibrary'),
            style: TextStyle(
              color: widget.theme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            _stageError ?? '',
            style: TextStyle(color: widget.theme.textSecondary, fontSize: 12),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: librarySymbols.length,
            itemExtent: 58,
            scrollCacheExtent: const ScrollCacheExtent.pixels(348),
            addAutomaticKeepAlives: false,
            itemBuilder: (context, index) {
              final symbol = librarySymbols[index];
              return ListTile(
                leading: Icon(
                  _symbolTypeIcon(symbol),
                  color: widget.theme.textSecondary,
                ),
                title: Text(
                  symbol.name,
                  style: TextStyle(color: widget.theme.textPrimary),
                ),
                subtitle: Text(
                  '${tr('sc_id')} ${symbol.id}',
                  style: TextStyle(
                    color: widget.theme.textSecondary,
                    fontSize: 11,
                  ),
                ),
                onTap: () => _showSymbolDetails(symbol),
              );
            },
          ),
        ),
      ],
    );
  }
}
