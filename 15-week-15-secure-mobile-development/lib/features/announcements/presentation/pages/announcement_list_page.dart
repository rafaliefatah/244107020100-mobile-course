import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/format.dart';
import '../../../../core/notifications/fcm_token_provider.dart';
import '../../../../core/telemetry/release_telemetry.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../notes/presentation/providers/note_providers.dart';
import '../../domain/entities/announcement.dart';
import '../providers/announcement_providers.dart';

class AnnouncementListPage extends ConsumerWidget {
  const AnnouncementListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(announcementListProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: [
          IconButton(
            icon: const Icon(Icons.feedback_outlined),
            tooltip: 'Kirim masukan beta',
            onPressed: () async {
              await ref
                  .read(releaseTelemetryProvider)
                  .logBetaFeedbackSent(screenName: 'home');
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Masukan beta dicatat.')),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: 'Asisten Kampus AI',
            onPressed: () => context.push(AppRoutes.aiAssistant),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: announcements.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('Pengumuman gagal dimuat. Silakan coba lagi.'),
        ),
        data: (result) {
          if (result.message != null) {
            return Center(child: Text(result.message!));
          }
          final count = result.announcements.length;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: count + 4,
            itemBuilder: (context, index) {
              if (index == 0) {
                return kDebugMode
                    ? const RepaintBoundary(child: _FcmTokenBanner())
                    : const SizedBox.shrink();
              }
              if (index == 1) {
                return const _SectionHeader('Daftar Pengumuman Terbaru:');
              }
              if (index == count + 2) {
                return const _SectionHeader('Catatan Lokal:');
              }
              if (index == count + 3) {
                return const _NotesSection();
              }
              return _AnnouncementTile(
                announcement: result.announcements[index - 2],
              );
            },
          );
        },
      ),
    );
  }
}

class _FcmTokenBanner extends ConsumerWidget {
  const _FcmTokenBanner();

  static String _formatToken(String? token) {
    if (token == null || token.isEmpty) return 'Memuat token...';
    if (token.length <= 12) return token;
    return '${token.substring(0, 12)}...';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(
      fcmTokenProvider.select((value) => value.asData?.value),
    );
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.grey.shade200,
      child: Text(
        'FCM Token (Debug): ${_formatToken(token)}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _AnnouncementTile extends ConsumerWidget {
  const _AnnouncementTile({required this.announcement});

  final Announcement announcement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      title: Text(announcement.title),
      subtitle: Text('Diterbitkan ${formatDate(announcement.publishedAt)}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(AppRoutes.announcementDetail(announcement.id)),
    );
  }
}

class _NotesSection extends ConsumerWidget {
  const _NotesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(notesProvider)
        .when(
          data: (notesResult) {
            if (notesResult.failure case final failure?) {
              return ListTile(title: Text(failure.message));
            }
            if (notesResult.notes.isEmpty) {
              return const ListTile(title: Text('Belum ada catatan.'));
            }
            return Column(
              children: [
                for (final note in notesResult.notes)
                  ListTile(
                    title: Text(note.title),
                    subtitle: Text(
                      '${note.body.isEmpty ? '' : '${note.body}\n'}'
                      'Diperbarui ${formatDate(note.updatedAt)}',
                    ),
                  ),
              ],
            );
          },
          error: (_, _) => const ListTile(
            title: Text('Catatan gagal dimuat. Silakan coba lagi.'),
          ),
          loading: () => const ListTile(title: Text('Memuat catatan...')),
        );
  }
}
