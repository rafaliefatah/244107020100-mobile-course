abstract final class AppRoutes {
  static const login = '/login';
  static const home = '/';
  static const announcement = '/pengumuman/:id';
  static const aiAssistant = '/asisten-ai';

  static String announcementDetail(String id) => '/pengumuman/$id';
}
