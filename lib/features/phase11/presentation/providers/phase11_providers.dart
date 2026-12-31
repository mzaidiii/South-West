import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/phase11_models.dart';
import '../../data/phase11_repository.dart';

final supportTicketsProvider =
    FutureProvider.autoDispose<List<SupportTicketModel>>((ref) async {
      final isAuth = ref.watch(authControllerProvider).isAuthenticated;
      if (!isAuth) return const [];
      return ref.watch(phase11RepositoryProvider).listSupportTickets();
    });

final supportTicketDetailProvider =
    FutureProvider.autoDispose.family<SupportTicketModel, int>((ref, id) async {
      return ref.watch(phase11RepositoryProvider).getSupportTicket(id);
    });

final helpTopicsProvider = FutureProvider.autoDispose<
  ({List<HelpTopicModel> topics, SupportContactModel contact})
>((ref) async {
  return ref.watch(phase11RepositoryProvider).getHelpTopics();
});

final supportContactProvider = FutureProvider.autoDispose<SupportContactModel>(
  (ref) async {
    return ref.watch(phase11RepositoryProvider).getSupportContact();
  },
);

final legalPagesProvider = FutureProvider.autoDispose<List<LegalPageModel>>((
  ref,
) async {
  return ref.watch(phase11RepositoryProvider).listLegalPages();
});

final legalPageDetailProvider =
    FutureProvider.autoDispose.family<LegalPageModel, String>((
      ref,
      slug,
    ) async {
      return ref.watch(phase11RepositoryProvider).getLegalPage(slug);
    });
