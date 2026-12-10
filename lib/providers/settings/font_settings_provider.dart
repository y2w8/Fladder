import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fladder/providers/settings/subtitle_settings_provider.dart';
import 'package:fladder/providers/shared_provider.dart';

class CustomFontEntry {
  final String family;
  final String displayName;
  final String fileName;

  const CustomFontEntry({
    required this.family,
    required this.displayName,
    required this.fileName,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'family': family,
      'displayName': displayName,
      'fileName': fileName,
    };
  }

  factory CustomFontEntry.fromMap(Map<String, dynamic> map) {
    return CustomFontEntry(
      family: map['family'] as String? ?? '',
      displayName: map['displayName'] as String? ?? '',
      fileName: map['fileName'] as String? ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CustomFontEntry &&
        other.family == family &&
        other.displayName == displayName &&
        other.fileName == fileName;
  }

  @override
  int get hashCode => Object.hash(family, displayName, fileName);
}

class FontOption {
  final String id;
  final String label;
  final bool isCustom;
  final CustomFontEntry? customEntry;

  const FontOption({
    required this.id,
    required this.label,
    this.isCustom = false,
    this.customEntry,
  });
}

class FontSettingsModel {
  static const String rubikFontId = 'Rubik';
  static const String openSansFontId = 'OpenSans';
  static const String thmanyahFontId = 'ThmanyahSans';
  static const String systemFontId = '__system__';
  static const String prefsKey = 'fontSettings';

  final String uiFontFamily;
  final List<CustomFontEntry> customFonts;

  const FontSettingsModel({
    this.uiFontFamily = rubikFontId,
    this.customFonts = const [],
  });

  FontSettingsModel copyWith({
    String? uiFontFamily,
    List<CustomFontEntry>? customFonts,
  }) {
    return FontSettingsModel(
      uiFontFamily: uiFontFamily ?? this.uiFontFamily,
      customFonts: customFonts ?? this.customFonts,
    );
  }

  List<FontOption> allOptions({required String defaultFontId}) {
    return [
      FontOption(
        id: rubikFontId,
        label: defaultFontId == rubikFontId ? 'Rubik (Default)' : 'Rubik',
      ),
      const FontOption(
        id: thmanyahFontId,
        label: 'Thmanyah Sans (ثمانية)',
      ),
      FontOption(
        id: openSansFontId,
        label: defaultFontId == openSansFontId ? 'OpenSans (Default)' : 'OpenSans',
      ),
      const FontOption(
        id: systemFontId,
        label: 'System',
      ),
      ...customFonts.map(
        (entry) => FontOption(
          id: entry.family,
          label: entry.displayName,
          isCustom: true,
          customEntry: entry,
        ),
      ),
    ];
  }

  String displayLabelFor(String? fontId, {required String defaultFontId}) {
    final effectiveId = (fontId == null || fontId.isEmpty) ? defaultFontId : fontId;
    for (final option in allOptions(defaultFontId: defaultFontId)) {
      if (option.id == effectiveId) {
        return option.label;
      }
    }
    return effectiveId;
  }

  static String? resolveFontFamily(String? fontId, {required String defaultFontId}) {
    final effectiveId = (fontId == null || fontId.isEmpty) ? defaultFontId : fontId;
    if (effectiveId == systemFontId) {
      return null;
    }
    return effectiveId;
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uiFontFamily': uiFontFamily,
      'customFonts': customFonts.map((e) => e.toMap()).toList(),
    };
  }

  String toJson() => json.encode(toMap());

  factory FontSettingsModel.fromJson(String source) {
    final decoded = json.decode(source);
    if (decoded is Map<String, dynamic>) {
      return FontSettingsModel.fromMap(decoded);
    }
    return const FontSettingsModel();
  }

  factory FontSettingsModel.fromMap(Map<String, dynamic> map) {
    final rawFonts = map['customFonts'];
    final parsedFonts = <CustomFontEntry>[];
    if (rawFonts is List) {
      for (final item in rawFonts) {
        if (item is Map) {
          final entry = CustomFontEntry.fromMap(Map<String, dynamic>.from(item));
          if (entry.family.isNotEmpty && entry.fileName.isNotEmpty) {
            parsedFonts.add(entry);
          }
        }
      }
    }
    final uiFont = map['uiFontFamily'] as String?;
    return FontSettingsModel(
      uiFontFamily: (uiFont == null || uiFont.isEmpty) ? rubikFontId : uiFont,
      customFonts: parsedFonts,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FontSettingsModel &&
        other.uiFontFamily == uiFontFamily &&
        listEquals(other.customFonts, customFonts);
  }

  @override
  int get hashCode => Object.hash(uiFontFamily, Object.hashAll(customFonts));
}

FontSettingsModel readPersistedFontSettings(SharedPreferences prefs) {
  final raw = prefs.getString(FontSettingsModel.prefsKey);
  if (raw == null || raw.isEmpty) {
    return const FontSettingsModel();
  }
  try {
    return FontSettingsModel.fromJson(raw);
  } catch (e) {
    log('Failed to parse persisted font settings: $e');
    return const FontSettingsModel();
  }
}

Future<void> loadCustomFontsIntoEngine(FontSettingsModel settings, Directory appDocsDir) async {
  if (kIsWeb || appDocsDir.path.isEmpty) return;
  final fontsDir = Directory(p.join(appDocsDir.path, 'custom_fonts'));
  if (!await fontsDir.exists()) return;

  for (final entry in settings.customFonts) {
    try {
      final file = File(p.join(fontsDir.path, entry.fileName));
      if (!await file.exists()) continue;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) continue;
      final loader = FontLoader(entry.family);
      loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await loader.load();
    } catch (e) {
      log('Failed to load custom font ${entry.displayName}: $e');
    }
  }
}

final fontSettingsProvider = StateNotifierProvider<FontSettingsNotifier, FontSettingsModel>((ref) {
  throw UnimplementedError('fontSettingsProvider must be overridden in ProviderScope');
});

class FontSettingsNotifier extends StateNotifier<FontSettingsModel> {
  FontSettingsNotifier(
    this.ref, {
    required this.appDocsDir,
    required FontSettingsModel initialState,
  }) : super(initialState);

  final Ref ref;
  final Directory appDocsDir;

  static const Set<String> _supportedExtensions = {'.ttf', '.otf', '.ttc'};

  void _persist() {
    ref.read(sharedPreferencesProvider).setString(FontSettingsModel.prefsKey, state.toJson());
  }

  void setUiFont(String fontFamily) {
    state = state.copyWith(uiFontFamily: fontFamily);
    _persist();
  }

  Future<CustomFontEntry?> importCustomFont() async {
    if (kIsWeb) return null;

    final picked = await FilePicker.pickFile(type: FileType.any);
    if (picked == null) return null;

    try {
      final ext = p.extension(picked.name).toLowerCase();
      if (!_supportedExtensions.contains(ext)) {
        throw const FormatException('Please select a .ttf, .otf, or .ttc font file.');
      }

      Uint8List? bytes;
      final pickedPath = picked.path;
      if (pickedPath != null && pickedPath.isNotEmpty) {
        final sourceFile = File(pickedPath);
        if (await sourceFile.exists()) {
          bytes = await sourceFile.readAsBytes();
        }
      }
      bytes ??= picked.bytes;

      if (bytes == null || bytes.isEmpty) {
        throw const FormatException('Could not read the selected font file.');
      }

      final baseName = p.basenameWithoutExtension(picked.name).trim();
      final displayName = baseName
          .replaceAll(RegExp(r'[_-]+'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final sanitized = baseName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${timestamp}_${sanitized.isEmpty ? 'font' : sanitized}$ext';
      final family = 'custom_${timestamp}_${sanitized.isEmpty ? 'font' : sanitized}';

      final fontsDir = Directory(p.join(appDocsDir.path, 'custom_fonts'));
      if (!await fontsDir.exists()) {
        await fontsDir.create(recursive: true);
      }

      final destFile = File(p.join(fontsDir.path, fileName));
      await destFile.writeAsBytes(bytes, flush: true);

      final loader = FontLoader(family);
      loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await loader.load();

      final entry = CustomFontEntry(
        family: family,
        displayName: displayName.isEmpty ? 'Custom Font' : displayName,
        fileName: fileName,
      );

      state = state.copyWith(customFonts: [...state.customFonts, entry]);
      _persist();
      return entry;
    } finally {
      try {
        await FilePicker.clearTemporaryFiles();
      } catch (_) {}
    }
  }

  Future<void> deleteCustomFont(CustomFontEntry entry) async {
    final updatedFonts = state.customFonts.where((e) => e.family != entry.family).toList();
    final updatedUiFont =
        state.uiFontFamily == entry.family ? FontSettingsModel.rubikFontId : state.uiFontFamily;

    state = state.copyWith(
      uiFontFamily: updatedUiFont,
      customFonts: updatedFonts,
    );
    _persist();

    final currentSubFont = ref.read(subtitleSettingsProvider).fontFamily;
    if (currentSubFont == entry.family) {
      ref.read(subtitleSettingsProvider.notifier).setFontFamily(FontSettingsModel.openSansFontId);
    }

    if (!kIsWeb && appDocsDir.path.isNotEmpty) {
      try {
        final file = File(p.join(appDocsDir.path, 'custom_fonts', entry.fileName));
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        log('Failed to delete custom font file ${entry.fileName}: $e');
      }
    }
  }
}
