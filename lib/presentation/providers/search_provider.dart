import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/data/database/database_provider.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/domain/entities/mood.dart';
import 'package:my_listener/domain/entities/tag_entity.dart';
import 'package:my_listener/data/repositories/entry_repository_impl.dart';

// ─── Search Filter State ──────────────────────────────────────────────────────

class SearchFilters {
  const SearchFilters({
    this.query = '',
    this.mood,
    this.dateFrom,
    this.dateTo,
    this.tag,
  });

  final String query;
  final Mood? mood;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final TagEntity? tag;

  bool get hasActiveFilters =>
      query.isNotEmpty || mood != null || dateFrom != null || dateTo != null || tag != null;

  SearchFilters copyWith({
    String? query,
    Mood? mood,
    bool clearMood = false,
    DateTime? dateFrom,
    bool clearDateFrom = false,
    DateTime? dateTo,
    bool clearDateTo = false,
    TagEntity? tag,
    bool clearTag = false,
  }) {
    return SearchFilters(
      query: query ?? this.query,
      mood: clearMood ? null : mood ?? this.mood,
      dateFrom: clearDateFrom ? null : dateFrom ?? this.dateFrom,
      dateTo: clearDateTo ? null : dateTo ?? this.dateTo,
      tag: clearTag ? null : tag ?? this.tag,
    );
  }

  SearchFilters clearAll() => const SearchFilters();
}

// ─── Search Notifier ──────────────────────────────────────────────────────────

class SearchState {
  const SearchState({
    this.filters = const SearchFilters(),
    this.results = const [],
    this.isLoading = false,
  });

  final SearchFilters filters;
  final List<EntryEntity> results;
  final bool isLoading;

  SearchState copyWith({
    SearchFilters? filters,
    List<EntryEntity>? results,
    bool? isLoading,
  }) {
    return SearchState(
      filters: filters ?? this.filters,
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class SearchNotifier extends StateNotifier<SearchState> {
  SearchNotifier(this._ref) : super(const SearchState());

  final Ref _ref;

  Future<void> search(SearchFilters filters) async {
    state = state.copyWith(filters: filters, isLoading: true);

    final db = _ref.read(databaseProvider);
    final repo = _ref.read(entryRepositoryProvider);

    final rawResults = await db.searchEntries(
      query: filters.query.isEmpty ? null : filters.query,
      moodFilter: filters.mood?.dbValue,
      dateFrom: filters.dateFrom,
      dateTo: filters.dateTo,
      tagId: filters.tag?.id,
    );

    // Map raw Drift rows to domain entities via the entry repository mapper
    final entities = await Future.wait(
      rawResults.map((r) => repo.getEntryById(r.id)).toList(),
    ).then((list) => list.whereType<EntryEntity>().toList());

    state = state.copyWith(results: entities, isLoading: false);
  }

  void clearAll() => state = const SearchState();
}

final searchProvider =
    StateNotifierProvider.autoDispose<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(ref);
});
