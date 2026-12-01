import '../models/models.dart';
import 'abyss_resolver.dart';
import 'animetvn_api.dart';

class ResolveResult {
  final List<VideoSource> sources;
  final String? error;
  ResolveResult({required this.sources, this.error});
  bool get ok => sources.isNotEmpty;
}

class VideoResolver {
  static Future<ResolveResult> resolve({
    required AnimeTVNApi api,
    required ServerEntry srv,
    required String referer,
  }) async {
    final name = srv.name.toUpperCase();

    if (name.contains('HYD')) {
      final embed = await api.serverUrl(srv, referer);
      if (embed == null || embed.isEmpty) {
        return ResolveResult(sources: [], error: 'HYD: không lấy được embed URL');
      }
      final srcs = await AbyssResolver.resolve(embed);
      if (srcs.isEmpty) {
        return ResolveResult(
            sources: [],
            error: 'HYD: abyss từ chối — thử lại hoặc chọn server khác');
      }
      return ResolveResult(sources: srcs);
    }

    if (name.contains('TVN')) {
      return ResolveResult(sources: [], error: 'TVN: domain playhbq.xyz đã chết');
    }
    if (name.contains('LOT')) {
      return ResolveResult(sources: [], error: 'LOT: lotus.animeuk.net không kết nối được');
    }
    if (name.contains('FEB')) {
      return ResolveResult(sources: [], error: 'FEB: server trả 401, cần auth nội bộ');
    }
    if (name.contains('OKU')) {
      return ResolveResult(sources: [], error: 'OKU: ok.ru chặn lấy metadata ngoài session');
    }

    return ResolveResult(sources: [], error: 'server ${srv.name} chưa hỗ trợ resolve');
  }
}
