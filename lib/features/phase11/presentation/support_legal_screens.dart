import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../phase8/presentation/order_detail_screens.dart';
import '../data/models/phase11_models.dart';
import '../data/phase11_repository.dart';
import 'providers/phase11_providers.dart';

/// Help Center screen matching Figma `5:14275` (`GET /help/topics`,
/// `GET /help/articles?q=`, `GET /support/contact`, link to Support Tickets).
class HelpCenterScreen extends ConsumerStatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  ConsumerState<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends ConsumerState<HelpCenterScreen> {
  final _searchCtrl = TextEditingController();
  List<HelpArticleModel> _articles = const [];
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim().length < 2) {
      setState(() => _articles = const []);
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await ref
          .read(phase11RepositoryProvider)
          .searchHelpArticles(q);
      if (!mounted) return;
      setState(() {
        _articles = results;
        _searching = false;
      });
    } catch (_) {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _launch(Uri uri, {required String fallbackLabel, required String fallbackValue}) async {
    try {
      final launched = await launchUrl(uri);
      if (launched) return;
    } catch (_) {
      // Fall back to copying value below (e.g. simulator or no Mail/Phone app).
    }
    if (!mounted) return;
    await Clipboard.setData(ClipboardData(text: fallbackValue));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          persist: false,
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.actionPrimary,
          content: Text('$fallbackLabel copied: $fallbackValue'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final topicsAsync = ref.watch(helpTopicsProvider);
    final contactAsync = ref.watch(supportContactProvider);

    return Phase8Scaffold(
      title: 'Help center',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F7),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: _search,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  icon: Icon(Icons.search, size: 19),
                  hintText: 'Search help articles',
                ),
              ),
            ),
            if (_searching) ...[
              const SizedBox(height: 12),
              const Center(
                child: CircularProgressIndicator(color: AppColors.actionPrimary),
              ),
            ] else if (_articles.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Search results',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              for (final a in _articles)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (a.snippet != null && a.snippet!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(a.snippet!, style: AppTypography.bodySecondary),
                      ],
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Common topics',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.labelVibrantSecondary,
              ),
            ),
            const SizedBox(height: 6),
            topicsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.actionPrimary,
                  ),
                ),
              ),
              error: (_, _) => const Text(
                'Could not load help topics.',
                style: AppTypography.errorCaption,
              ),
              data: (res) => Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < res.topics.length; i++) ...[
                      ListTile(
                        title: Text(
                          res.topics[i].title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: res.topics[i].description != null
                            ? Text(
                                res.topics[i].description!,
                                style: const TextStyle(fontSize: 12),
                              )
                            : null,
                        trailing: const Icon(Icons.chevron_right, size: 18),
                      ),
                      if (i < res.topics.length - 1) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Contact support',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.labelVibrantSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.support_agent_outlined),
                    title: const Text(
                      'Support tickets',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => context.push('/support/tickets'),
                  ),
                  if (contactAsync.asData?.value.phone != null) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.phone_outlined),
                      title: const Text(
                        'Call support',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(contactAsync.asData!.value.phone!),
                      onTap: () {
                        final raw = contactAsync.asData!.value.phone!;
                        final cleaned = raw.replaceAll(RegExp(r'[^0-9+]'), '');
                        _launch(
                          Uri(scheme: 'tel', path: cleaned),
                          fallbackLabel: 'Phone',
                          fallbackValue: raw.trim(),
                        );
                      },
                    ),
                  ],
                  if (contactAsync.asData?.value.email != null) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.email_outlined),
                      title: const Text(
                        'Email support',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(contactAsync.asData!.value.email!),
                      onTap: () {
                        final email = contactAsync.asData!.value.email!.trim();
                        _launch(
                          Uri(scheme: 'mailto', path: email),
                          fallbackLabel: 'Email',
                          fallbackValue: email,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Support Tickets list + create (`GET`/`POST /support/tickets`).
class SupportTicketsScreen extends ConsumerWidget {
  const SupportTicketsScreen({super.key});

  Future<void> _newTicketDialog(BuildContext context, WidgetRef ref) async {
    final subjectCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New support ticket'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: subjectCtrl,
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: msgCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'How can we help?'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (created != true ||
        subjectCtrl.text.trim().isEmpty ||
        msgCtrl.text.trim().isEmpty) {
      return;
    }
    try {
      final ticket = await ref
          .read(phase11RepositoryProvider)
          .createSupportTicket(
            subject: subjectCtrl.text,
            message: msgCtrl.text,
          );
      ref.invalidate(supportTicketsProvider);
      if (context.mounted && ticket.id > 0) {
        context.push('/support/tickets/${ticket.id}');
      }
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuth = ref.watch(authControllerProvider).isAuthenticated;
    final ticketsAsync = ref.watch(supportTicketsProvider);

    return Phase8Scaffold(
      title: 'Support Tickets',
      trailing: isAuth
          ? IconButton(
              onPressed: () => _newTicketDialog(context, ref),
              icon: const Icon(Icons.add, color: AppColors.labelPrimary),
            )
          : null,
      body: !isAuth
          ? Center(
              child: ElevatedButton(
                onPressed: () => context.go('/welcome'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Sign in to view tickets'),
              ),
            )
          : ticketsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: AppColors.actionPrimary,
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(err.toString(), style: AppTypography.errorCaption),
                ),
              ),
              data: (tickets) {
                if (tickets.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'No support tickets yet',
                            style: AppTypography.sheetHeading,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () => _newTicketDialog(context, ref),
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                backgroundColor: AppColors.actionPrimary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                              ),
                              child: const Text('Create ticket'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    for (final t in tickets) ...[
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: ListTile(
                          title: Text(
                            t.subject,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(t.status.toUpperCase()),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/support/tickets/${t.id}'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),
    );
  }
}

/// Ticket message thread & reply (`GET /support/tickets/{id}`, `POST /messages`).
class SupportTicketDetailScreen extends ConsumerStatefulWidget {
  const SupportTicketDetailScreen({super.key, required this.ticketId});
  final int ticketId;

  @override
  ConsumerState<SupportTicketDetailScreen> createState() =>
      _SupportTicketDetailScreenState();
}

class _SupportTicketDetailScreenState
    extends ConsumerState<SupportTicketDetailScreen> {
  final _replyCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final msg = _replyCtrl.text.trim();
    if (msg.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(phase11RepositoryProvider)
          .replyToSupportTicket(ticketId: widget.ticketId, message: msg);
      _replyCtrl.clear();
      ref.invalidate(supportTicketDetailProvider(widget.ticketId));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ticketAsync = ref.watch(supportTicketDetailProvider(widget.ticketId));
    return Phase8Scaffold(
      title: 'Ticket #${widget.ticketId}',
      body: ticketAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(err.toString(), style: AppTypography.errorCaption),
          ),
        ),
        data: (ticket) => Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Text(
                    ticket.subject,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final m in ticket.messages) ...[
                    Align(
                      alignment: m.isCustomer
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: m.isCustomer
                              ? AppColors.successBannerBg
                              : const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(m.message),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!ticket.isClosed)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _replyCtrl,
                          decoration: InputDecoration(
                            hintText: 'Reply...',
                            filled: true,
                            fillColor: const Color(0xFFF2F2F7),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: _sending ? null : _send,
                        icon: const Icon(
                          Icons.send,
                          color: AppColors.actionPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Live legal page viewer replacing `LegalPlaceholderScreen` (`GET /legal/{slug}`).
class LegalContentScreen extends ConsumerWidget {
  const LegalContentScreen({
    super.key,
    required this.slug,
    required this.fallbackTitle,
  });

  final String slug;
  final String fallbackTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageAsync = ref.watch(legalPageDetailProvider(slug));
    return Phase8Scaffold(
      title: fallbackTitle,
      body: pageAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Legal content for "$fallbackTitle" is not yet published on the server.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySecondary,
            ),
          ),
        ),
        data: (page) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Text(
              page.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text(
              page.content?.isNotEmpty == true
                  ? page.content!
                  : 'No content available.',
              style: AppTypography.bodySecondary,
            ),
          ],
        ),
      ),
    );
  }
}
