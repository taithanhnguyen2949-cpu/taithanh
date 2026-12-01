import 'dart:convert';
import 'package:dio/dio.dart';
import '../models/models.dart';
import 'animetvn_api.dart' show kUA;

class AbyssResolver {
  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
    validateStatus: (_) => true,
  ));

  /// Trả về danh sách nguồn phát. Rỗng = không resolve được.
  static Future<List<VideoSource>> resolve(String embedUrl) async {
    final vid = _extractId(embedUrl);
    if (vid == null) return [];

    // Đường 1: endpoint jwplayer8 chính thức — nhẹ, nhanh, không cần decrypt
    final direct = await _tryJwplayer8(vid);
    if (direct.isNotEmpty) return direct;

    // Đường 2: parse HTML embed rồi gửi qua API decode công khai
    final viaApi = await _tryPublicDecApi(embedUrl, vid);
    if (viaApi.isNotEmpty) return viaApi;

    return [];
  }

  static String? _extractId(String url) {
    // https://playhydrax.com/?v=ABC  -> ABC
    // https://abyss.to/e/ABC         -> ABC
    try {
      final u = Uri.parse(url);
      final v = u.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
      final segs = u.pathSegments;
      if (segs.length >= 2 && segs[0] == 'e') return segs[1];
    } catch (_) {}
    return null;
  }

  static Future<List<VideoSource>> _tryJwplayer8(String vid) async {
    try {
      final r = await _dio.get(
        'https://abyss.to/jwplayer8/sources/$vid',
        options: Options(headers: {
          'User-Agent': kUA,
          'Referer': 'https://abyss.to/',
          'Accept': 'application/json, */*',
          'Origin': 'https://abyss.to',
        }),
      );
      if (r.statusCode != 200) return [];
      final data = r.data is String ? jsonDecode(r.data) : r.data;
      return _parseSources(data);
    } catch (_) {
      return [];
    }
  }

  static Future<List<VideoSource>> _tryPublicDecApi(String embedUrl, String vid) async {
    try {
      // Lấy HTML embed để tìm chuỗi mã hoá
      final emb = await _dio.get(
        'https://abyss.to/e/$vid',
        options: Options(headers: {
          'User-Agent': kUA,
          'Referer': 'https://playhydrax.com/',
        }),
      );
      if (emb.statusCode != 200) return [];
      final html = emb.data.toString();

      // abyss nhét ciphertext vào một trong các biến này
      final pats = [
        RegExp(r'''data\s*=\s*["']([A-Za-z0-9+/=]+)["']'''),
        RegExp(r'''sources\s*:\s*["']([A-Za-z0-9+/=]{40,})["']'''),
        RegExp(r'''const\s+\w+\s*=\s*["']([A-Za-z0-9+/=]{40,})["']'''),
      ];
      String? cipher;
      for (final p in pats) {
        final m = p.firstMatch(html);
        if (m != null) {
          cipher = m.group(1);
          break;
        }
      }
      if (cipher == null) return [];

      // API công khai chuyên decode abyss
      final dec = await _dio.get(
        'https://enc-dec.app/api/dec-abyss',
        queryParameters: {'text': cipher, 'agent': kUA},
        options: Options(headers: {
          'User-Agent': kUA,
          'Referer': 'https://abyss.to/',
          'Accept': 'application/json',
        }),
      );
      if (dec.statusCode != 200) return [];
      final data = dec.data is String ? jsonDecode(dec.data) : dec.data;
      return _parseSources(data);
    } catch (_) {
      return [];
    }
  }

  static List<VideoSource> _parseSources(dynamic data) {
    final list = <VideoSource>[];
    dynamic srcs;
    if (data is Map) {
      srcs = data['sources'] ?? data['result']?['sources'] ?? data['data'];
    } else if (data is List) {
      srcs = data;
    }
    if (srcs is! List) return list;
    for (final s in srcs) {
      if (s is! Map) continue;
      final file = s['file'] ?? s['url'] ?? s['src'];
      if (file == null) continue;
      final url = file.toString();
      if (!url.startsWith('http')) continue;
      final label = s['label']?.toString() ?? s['quality']?.toString() ?? 'auto';
      final type = url.contains('.m3u8') ? 'm3u8' : 'mp4';
      list.add(VideoSource(url: url, label: label, type: type));
    }
    // Ưu tiên chất lượng cao: sắp xếp label giảm dần
    list.sort((a, b) => _q(b.label).compareTo(_q(a.label)));
    return list;
  }

  static int _q(String label) {
    final m = RegExp(r'(\d+)').firstMatch(label);
    return m == null ? 0 : int.parse(m.group(1)!);
  }
}
