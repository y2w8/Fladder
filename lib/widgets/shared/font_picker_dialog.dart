import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fladder/providers/settings/font_settings_provider.dart';

Future<void> showFontPickerDialog({
  required BuildContext context,
  required String title,
  required String selectedFontId,
  required String defaultFontId,
  required ValueChanged<String> onSelected,
}) async {
  await showDialog<void>(
    context: context,
    builder: (context) => _FontPickerDialog(
      title: title,
      selectedFontId: selectedFontId,
      defaultFontId: defaultFontId,
      onSelected: onSelected,
    ),
  );
}

class _FontPickerDialog extends ConsumerStatefulWidget {
  final String title;
  final String selectedFontId;
  final String defaultFontId;
  final ValueChanged<String> onSelected;

  const _FontPickerDialog({
    required this.title,
    required this.selectedFontId,
    required this.defaultFontId,
    required this.onSelected,
  });

  @override
  ConsumerState<_FontPickerDialog> createState() => _FontPickerDialogState();
}

class _FontPickerDialogState extends ConsumerState<_FontPickerDialog> {
  late String _selectedId = widget.selectedFontId;
  bool _importing = false;
  String? _errorText;

  Future<void> _handleImport() async {
    setState(() {
      _importing = true;
      _errorText = null;
    });
    try {
      final entry = await ref.read(fontSettingsProvider.notifier).importCustomFont();
      if (!mounted) return;
      if (entry != null) {
        setState(() {
          _selectedId = entry.family;
        });
        widget.onSelected(entry.family);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e is FormatException ? e.message : 'Failed to import font: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
        });
      }
    }
  }

  Future<void> _handleDelete(CustomFontEntry entry) async {
    await ref.read(fontSettingsProvider.notifier).deleteCustomFont(entry);
    if (!mounted) return;
    if (_selectedId == entry.family) {
      setState(() {
        _selectedId = widget.defaultFontId;
      });
      widget.onSelected(widget.defaultFontId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fontSettings = ref.watch(fontSettingsProvider);
    final options = fontSettings.allOptions(defaultFontId: widget.defaultFontId);
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: (MediaQuery.sizeOf(context).width * 0.85).clamp(280.0, 520.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _errorText!,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options[index];
                  final isSelected = option.id == _selectedId;
                  final previewFamily = FontSettingsModel.resolveFontFamily(
                    option.id,
                    defaultFontId: widget.defaultFontId,
                  );

                  return ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    selected: isSelected,
                    selectedTileColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
                    leading: Icon(
                      isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                    ),
                    title: Text(
                      option.label,
                      style: TextStyle(
                        fontSize: theme.textTheme.titleMedium?.fontSize,
                        fontWeight: theme.textTheme.titleMedium?.fontWeight,
                        color: theme.colorScheme.onSurface,
                        fontFamily: previewFamily,
                      ),
                    ),
                    subtitle: Text(
                      'Abc 123 • مرحبا بالعالم',
                      style: TextStyle(
                        fontSize: theme.textTheme.bodyMedium?.fontSize,
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFamily: previewFamily,
                      ),
                    ),
                    trailing: option.isCustom && option.customEntry != null
                        ? IconButton(
                            tooltip: 'Remove font',
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: theme.colorScheme.error,
                            ),
                            onPressed: () => _handleDelete(option.customEntry!),
                          )
                        : null,
                    onTap: () {
                      setState(() {
                        _selectedId = option.id;
                      });
                      widget.onSelected(option.id);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (!kIsWeb)
          FilledButton.tonal(
            onPressed: _importing ? null : _handleImport,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_importing)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  const Icon(Icons.upload_file_rounded, size: 18),
                const SizedBox(width: 8),
                const Text('Import .ttf / .otf'),
              ],
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
