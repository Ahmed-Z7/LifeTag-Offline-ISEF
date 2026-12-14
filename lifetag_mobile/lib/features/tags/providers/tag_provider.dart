import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/persistence/persistence_service.dart';
import '../../../providers/providers.dart';
import '../services/tag_service.dart';

class TagState {
  final bool isLoading;
  final String? error;
  final Map<String, dynamic>? linkedTag;

  TagState({
    this.isLoading = false,
    this.error,
    this.linkedTag,
  });

  bool get isLinked => linkedTag != null;

  TagState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? linkedTag,
  }) {
    return TagState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      linkedTag: linkedTag ?? this.linkedTag,
    );
  }
}

class TagNotifier extends StateNotifier<TagState> {
  final TagService _tagService;
  final PersistenceService _persistence;

  TagNotifier(this._tagService, this._persistence) : super(TagState()) {
    _init();
  }

  Future<void> _init() async {
    final userId = _persistence.getUserId();
    if (userId != null) {
      await fetchStatus(int.parse(userId));
    }
  }

  Future<void> fetchStatus(int guardianId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _tagService.getStatus(guardianId);
      if (response.data['success'] == true) {
        state = state.copyWith(
          isLoading: false,
          linkedTag: response.data['data'],
        );
      } else {
        state = state.copyWith(isLoading: false, error: response.data['message']);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Failed to fetch status.');
    }
  }

  Future<bool> linkTag(int guardianId, String tagCode) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _tagService.linkTag(guardianId, tagCode);
      if (response.data['success'] == true) {
        await fetchStatus(guardianId);
        return true;
      } else {
        state = state.copyWith(isLoading: false, error: response.data['message']);
        return false;
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Linking failed. Network error.');
      return false;
    }
  }

  Future<bool> delinkTag(int guardianId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _tagService.delinkTag(guardianId);
      if (response.data['success'] == true) {
        state = TagState(); // Reset state
        return true;
      } else {
        state = state.copyWith(isLoading: false, error: response.data['message']);
        return false;
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Delinking failed.');
      return false;
    }
  }
}

final tagServiceProvider = Provider<TagService>((ref) {
  final client = ref.watch(dioClientProvider);
  return TagService(client);
});

final tagNotifierProvider = StateNotifierProvider<TagNotifier, TagState>((ref) {
  final tagService = ref.watch(tagServiceProvider);
  final persistence = ref.watch(persistenceServiceProvider);
  return TagNotifier(tagService, persistence);
});
