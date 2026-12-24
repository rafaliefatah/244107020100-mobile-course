import '../../../../core/failures/failure.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcement_repository.dart';
import '../data_sources/announcement_remote_data_source.dart';

class AnnouncementRepositoryImpl implements AnnouncementRepository {
  AnnouncementRepositoryImpl(
    this._remoteDataSource, {
    this.cacheTtl = const Duration(seconds: 60),
  });

  final AnnouncementRemoteDataSource _remoteDataSource;
  final Duration cacheTtl;

  List<Announcement>? _cache;
  Map<String, Announcement> _index = const <String, Announcement>{};
  DateTime? _cachedAt;

  @override
  Future<({List<Announcement> announcements, Failure? failure})>
  getAll() async {
    final cache = _cache;
    final cachedAt = _cachedAt;
    if (cache != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < cacheTtl) {
      return (announcements: cache, failure: null);
    }

    try {
      final fresh = await _remoteDataSource.getAnnouncements();
      _cache = List<Announcement>.unmodifiable(fresh);
      _index = {for (final item in fresh) item.id: item};
      _cachedAt = DateTime.now();
      return (announcements: _cache!, failure: null);
    } catch (error) {
      if (cache != null) {
        return (announcements: cache, failure: null);
      }
      return (
        announcements: const <Announcement>[],
        failure: failureFromException(error),
      );
    }
  }

  @override
  Future<({Announcement? announcement, Failure? failure})> getById(
    String id,
  ) async {
    final result = await getAll();
    if (result.failure case final failure?) {
      return (announcement: null, failure: failure);
    }
    final announcement = _index[id];
    if (announcement != null) {
      return (announcement: announcement, failure: null);
    }
    return (
      announcement: null,
      failure: const LocalFailure('Pengumuman tidak ditemukan.'),
    );
  }

  void invalidateCache() {
    _cache = null;
    _index = const <String, Announcement>{};
    _cachedAt = null;
  }
}
