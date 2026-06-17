import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/services/sync_service.dart';
import 'package:my_listener/data/repositories/entry_repository_impl.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/domain/entities/entry_block.dart';
import 'package:my_listener/domain/entities/mood.dart';
import 'package:my_listener/domain/repositories/entry_repository.dart';

// ─── Entries List (reactive stream) ──────────────────────────────────────────

/// Watches all diary entries as a reactive stream — auto-updates on any change
final entriesStreamProvider = StreamProvider<List<EntryEntity>>((ref) {
  return ref.watch(entryRepositoryProvider).watchAllEntries();
});

// ─── Editor State ─────────────────────────────────────────────────────────────

enum EditorStatus { idle, saving, saved, error }

class EditorState {
  const EditorState({
    this.title = '',
    this.isSaving = false,
    this.status = EditorStatus.idle,
    this.errorMessage,
    this.savedEntryId,
    this.isDirty = false,
    this.selectedMood,
    this.selectedDate,
    this.blocks = const [TextBlock(id: 'text_0', text: '')],
  });

  final String title;
  final bool isSaving;
  final EditorStatus status;
  final String? errorMessage;
  final int? savedEntryId;
  final bool isDirty;

  /// Currently selected mood in the editor (null = no mood set)
  final Mood? selectedMood;

  /// Currently selected date
  final DateTime? selectedDate;

  /// Currently loaded document blocks
  final List<EntryBlock> blocks;

  EditorState copyWith({
    String? title,
    bool? isSaving,
    EditorStatus? status,
    String? errorMessage,
    int? savedEntryId,
    bool? isDirty,
    Mood? selectedMood,
    bool clearMood = false,
    DateTime? selectedDate,
    List<EntryBlock>? blocks,
  }) {
    return EditorState(
      title: title ?? this.title,
      isSaving: isSaving ?? this.isSaving,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      savedEntryId: savedEntryId ?? this.savedEntryId,
      isDirty: isDirty ?? this.isDirty,
      selectedMood: clearMood ? null : selectedMood ?? this.selectedMood,
      selectedDate: selectedDate ?? this.selectedDate,
      blocks: blocks ?? this.blocks,
    );
  }
}

/// Notifier managing the entry editor: create / update / delete / autosave / mood
class EntryEditorNotifier extends StateNotifier<EditorState> {
  EntryEditorNotifier(this._repository, this._ref) : super(const EditorState());

  final EntryRepository _repository;
  final Ref _ref;

  /// The current draft's entry id (null when creating new)
  int? _currentId;

  /// Timer for auto-save debounce
  Timer? _autosaveTimer;

  /// Initialise for editing an existing entry (or new when [entryId] is null)
  void init(int? entryId, {Mood? existingMood, DateTime? existingDate, String? existingTitle, String? existingContent}) {
    _currentId = entryId;
    final parsedBlocks = EntryBlock.fromJsonList(existingContent ?? '');
    state = EditorState(
      title: existingTitle ?? '',
      savedEntryId: entryId,
      selectedMood: existingMood,
      selectedDate: existingDate ?? DateTime.now(),
      blocks: parsedBlocks,
    );
  }

  /// Update the draft title
  void updateTitle(String newTitle) {
    state = state.copyWith(title: newTitle, isDirty: true, status: EditorStatus.idle);
    _scheduleAutosave();
  }

  /// Update the text of a specific TextBlock
  void updateTextBlock(String id, String text) {
    final updatedBlocks = state.blocks.map((b) {
      if (b.id == id && b is TextBlock) {
        return b.copyWith(text: text);
      }
      return b;
    }).toList();
    state = state.copyWith(blocks: updatedBlocks, isDirty: true, status: EditorStatus.idle);
    _scheduleAutosave();
  }

  /// Update block details (e.g. resize, rotate properties)
  void updateBlock(String id, EntryBlock newBlock) {
    final updatedBlocks = state.blocks.map((b) => b.id == id ? newBlock : b).toList();
    state = state.copyWith(blocks: updatedBlocks, isDirty: true, status: EditorStatus.idle);
    _scheduleAutosave();
  }

  /// Insert a block at the specified index
  void insertBlock(int index, EntryBlock block) {
    final updatedBlocks = List<EntryBlock>.from(state.blocks);
    if (index >= 0 && index <= updatedBlocks.length) {
      updatedBlocks.insert(index, block);
    } else {
      updatedBlocks.add(block);
    }
    state = state.copyWith(blocks: updatedBlocks, isDirty: true, status: EditorStatus.idle);
    _scheduleAutosave();
  }

  /// Delete a block by id
  void deleteBlock(String id) {
    final updatedBlocks = state.blocks.where((b) => b.id != id).toList();
    // Ensure we always have at least one text block
    if (updatedBlocks.isEmpty) {
      updatedBlocks.add(TextBlock(id: 'text_${DateTime.now().millisecondsSinceEpoch}', text: ''));
    }
    state = state.copyWith(blocks: updatedBlocks, isDirty: true, status: EditorStatus.idle);
    _scheduleAutosave();
  }

  /// Reorder blocks
  void reorderBlocks(int oldIndex, int newIndex) {
    final updatedBlocks = List<EntryBlock>.from(state.blocks);
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = updatedBlocks.removeAt(oldIndex);
    updatedBlocks.insert(newIndex, item);
    state = state.copyWith(blocks: updatedBlocks, isDirty: true, status: EditorStatus.idle);
    _scheduleAutosave();
  }

  /// Change the selected mood and persist immediately if entry already exists
  Future<void> setMood(Mood? mood) async {
    final isClear = mood == null;
    state = state.copyWith(
      selectedMood: mood,
      clearMood: isClear,
      isDirty: true,
    );
    // Persist immediately if the entry has already been saved
    if (_currentId != null) {
      await _repository.updateMood(_currentId!, mood);
    }
  }

  /// Change the selected date
  void setDate(DateTime date) {
    state = state.copyWith(
      selectedDate: date,
      isDirty: true,
      status: EditorStatus.idle,
    );
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(seconds: 2), () {
      _performSave(isAutoSave: true);
    });
  }

  /// Explicitly save (user taps save button)
  Future<bool> save() async {
    _autosaveTimer?.cancel();
    return _performSave(isAutoSave: false);
  }

  Future<bool> _performSave({required bool isAutoSave}) async {
    if (!isAutoSave) {
      state = state.copyWith(isSaving: true, status: EditorStatus.idle);
    }

    try {
      final contentJson = EntryBlock.toJsonList(state.blocks);
      if (_currentId == null) {
        // Create new
        final id = await _repository.createEntry(
          title: state.title,
          content: contentJson,
          mood: state.selectedMood,
          createdAt: state.selectedDate,
        );
        _currentId = id;
        state = state.copyWith(
          isSaving: false,
          status: EditorStatus.saved,
          savedEntryId: id,
          isDirty: false,
        );
      } else {
        // Update existing
        await _repository.updateEntry(
          id: _currentId!,
          title: state.title,
          content: contentJson,
          mood: state.selectedMood,
          clearMood: state.selectedMood == null,
          createdAt: state.selectedDate,
        );
        state = state.copyWith(
          isSaving: false,
          status: EditorStatus.saved,
          savedEntryId: _currentId,
          isDirty: false,
        );
      }
      // Async trigger cloud sync
      _ref.read(syncServiceProvider).triggerSync();
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        status: EditorStatus.error,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  /// Delete the current entry (only valid when editing existing)
  Future<bool> delete() async {
    if (_currentId == null) return false;
    try {
      await _repository.deleteEntry(_currentId!);
      // Async trigger cloud sync
      _ref.read(syncServiceProvider).triggerSync();
      return true;
    } catch (e) {
      state = state.copyWith(
        status: EditorStatus.error,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    super.dispose();
  }
}

final entryEditorProvider =
    StateNotifierProvider.autoDispose<EntryEditorNotifier, EditorState>((ref) {
  return EntryEditorNotifier(ref.watch(entryRepositoryProvider), ref);
});

// ─── Single Entry Provider ────────────────────────────────────────────────────

/// Fetch a single entry by id (used by detail screen)
final entryByIdProvider =
    FutureProvider.autoDispose.family<EntryEntity?, int>((ref, id) {
  return ref.watch(entryRepositoryProvider).getEntryById(id);
});

// ─── Mood History Provider ────────────────────────────────────────────────────

/// Returns the last [count] entries that have a mood set, for the mood history strip
final moodHistoryProvider = Provider.autoDispose.family<List<EntryEntity>, int>(
  (ref, count) {
    final entries = ref.watch(entriesStreamProvider).valueOrNull ?? [];
    return entries.where((e) => e.mood != null).take(count).toList();
  },
);
