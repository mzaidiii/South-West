import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/phase10_models.dart';
import '../../data/phase10_repository.dart';

final notificationsListProvider =
    FutureProvider.autoDispose<List<AppNotificationModel>>((ref) async {
      final isAuth = ref.watch(authControllerProvider).isAuthenticated;
      if (!isAuth) return const [];
      return ref.watch(phase10RepositoryProvider).listNotifications();
    });

final unreadNotificationsCountProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  final isAuth = ref.watch(authControllerProvider).isAuthenticated;
  if (!isAuth) return 0;
  return ref.watch(phase10RepositoryProvider).getUnreadCount();
});

final notificationPrefsProvider =
    FutureProvider.autoDispose<NotificationPreferencesModel>((ref) async {
      final isAuth = ref.watch(authControllerProvider).isAuthenticated;
      if (!isAuth) return const NotificationPreferencesModel();
      return ref.watch(phase10RepositoryProvider).getPreferences();
    });
