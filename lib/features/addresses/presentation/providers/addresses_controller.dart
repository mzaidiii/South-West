import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/addresses_repository.dart';
import '../../data/models/address_model.dart';

/// Manages customer saved addresses (CRUD + default selection) via Riverpod.
class AddressesController extends AsyncNotifier<List<AddressModel>> {
  @override
  Future<List<AddressModel>> build() {
    return ref.watch(addressesRepositoryProvider).listAddresses();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(addressesRepositoryProvider).listAddresses(),
    );
  }

  Future<AddressModel> addAddress(Map<String, dynamic> payload) async {
    final created = await ref
        .read(addressesRepositoryProvider)
        .createAddress(payload);
    await refresh();
    return created;
  }

  Future<AddressModel> updateAddress(
    int id,
    Map<String, dynamic> payload,
  ) async {
    final updated = await ref
        .read(addressesRepositoryProvider)
        .updateAddress(id, payload);
    await refresh();
    return updated;
  }

  Future<void> deleteAddress(int id) async {
    await ref.read(addressesRepositoryProvider).deleteAddress(id);
    await refresh();
  }

  Future<AddressModel> setDefault(int id) async {
    final updated = await ref
        .read(addressesRepositoryProvider)
        .setDefaultAddress(id);
    await refresh();
    return updated;
  }
}

final addressesControllerProvider =
    AsyncNotifierProvider<AddressesController, List<AddressModel>>(
      AddressesController.new,
    );
