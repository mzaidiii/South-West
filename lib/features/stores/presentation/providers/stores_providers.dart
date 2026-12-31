import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/store_models.dart';
import '../../data/stores_repository.dart';

/// Tracks the customer's currently selected store across the app.
class SelectedStoreNotifier extends Notifier<StoreModel?> {
  @override
  StoreModel? build() => null;

  void select(StoreModel store) {
    state = store;
  }

  void clear() {
    state = null;
  }
}

final selectedStoreProvider =
    NotifierProvider<SelectedStoreNotifier, StoreModel?>(
      SelectedStoreNotifier.new,
    );

/// Query string for filtering the Store Locator list (`GET /stores?q=...`).
class StoreSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) {
    state = value;
  }
}

final storeSearchQueryProvider =
    NotifierProvider<StoreSearchQueryNotifier, String>(
      StoreSearchQueryNotifier.new,
    );

/// Unfiltered active stores list used to resolve the default active store
/// without being hijacked by Store Locator search queries.
final allStoresProvider = FutureProvider<List<StoreModel>>((ref) {
  return ref.watch(storesRepositoryProvider).listStores();
});

/// Loads active stores matching the current search query.
final storesListProvider = FutureProvider<List<StoreModel>>((ref) {
  final query = ref.watch(storeSearchQueryProvider);
  return ref.watch(storesRepositoryProvider).listStores(query: query);
});

/// Loads full details (hours, fees, holiday note, ETA) for a given store ID.
final storeDetailProvider = FutureProvider.family<StoreModel, int>((ref, id) {
  return ref.watch(storesRepositoryProvider).getStore(id);
});
