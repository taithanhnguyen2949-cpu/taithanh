import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import '../models/models.dart';

const String kBase = 'https://animetvn.gay';
const String kUA =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

String boDau(String s) {
  const src = 'àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ'
      'ÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬÈÉẺẼẸÊỀẾỂỄỆÌÍỈĨỊÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢÙÚỦŨỤƯỪỨỬỮỰỲÝỶỸỴĐ';
  const dst = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd'
      'AAAAAAAAAAAAAAAAAEEEEEEEEEEEIIIIIOOOOOOOOOOOOOOOOOUUUUUUUUUUUYYYYYD';
  final sb = StringBuffer();
  for (final ch in s.split('')) {
    final i = src.indexOf(ch);
    sb.write(i >= 0 ? dst[i] : ch);
  }
  return sb.toString();
}

class AnimeTVNApi {
  final Dio dio;
  final CookieJar cookieJar = CookieJar();
  String _xsrf = '';

  AnimeTVNApi()
      : dio = Dio(BaseOptions(
          baseUrl: kBase,
          headers: {
            'User-Agent': kUA,
            'Accept-Language': 'vi-VN,vi;q=0.9,en;q=0.8',
          },
          connectTimeout: const Duration(seconds: 25),
          receiveTimeout: const Duration(seconds: 25),
          validateStatus: (s) => s != null && s < 500,
        )) {
    dio.interceptors.add(CookieManager(cookieJar));
  }

  Future<void> boot() async {
    await dio.get('/');
    await _syncXsrf();
  }

  Future<void> _syncXsrf() async {
    final list = await cookieJar.loadForRequest(Uri.parse(kBase));
    for (final c in list) {
      if (c.name == 'XSRF-TOKEN') {
        _xsrf = Uri.decodeComponent(c.value);
        return;
      }
    }
    _xsrf = '';
  }

  Future<dynamic> _post(String path, Map<String, String> data, String referer) async {
    for (int i = 0; i < 2; i++) {
      final r = await dio.post(
        path,
        data: data,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers: {
            'X-XSRF-TOKEN': _xsrf,
            'X-Requested-With': 'XMLHttpRequest',
            'Accept': 'application/json, text/javascript, */*; q=0.01',
            'Referer': referer,
          },
          followRedirects: false,
          validateStatus: (_) => true,
        ),
      );
      if (r.statusCode == 419) {
        await boot();
        continue;
      }
      if (r.statusCode != 200) {
        throw Exception('HTTP ${r.statusCode} @ $path');
      }
      final ct = r.headers.value('content-type') ?? '';
      return ct.contains('json') ? r.data : r.data.toString();
    }
    throw Exception('CSRF fail');
  }

  Future<String> _get(String path) async {
    final r = await dio.get(path, options: Options(responseType: ResponseType.plain));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode} @ $path');
    return r.data.toString();
  }

  // 1. SEARCH
  Future<List<Film>> searchFull(String key) async {
    for (final k in [key, boDau(key)]) {
      try {
        final html = await _get('/tim-kiem/${Uri.encodeComponent(k)}.html');
        final res = _parseFilmLinks(html);
        if (res.isNotEmpty) return res;
      } catch (_) {}
    }
    return [];
  }

  List<Film> _parseFilmLinks(String html) {
    final re = RegExp(
        r'href="(?:https?://animetvn\.gay)?/thong-tin-phim/(f\d+)-([a-z0-9\-]+)\.html"');
    final out = <Film>[];
    final seen = <String>{};
    for (final m in re.allMatches(html)) {
      final fid = m.group(1)!;
      if (!seen.add(fid)) continue;
      out.add(Film(
        filmId: fid.substring(1),
        slug: m.group(2)!,
        ten: m.group(2)!.replaceAll('-', ' '),
      ));
    }
    return out;
  }

  // 2. FILM INFO
  Future<Film> film(String filmId, String slug) async {
    final html = await _get('/thong-tin-phim/f$filmId-$slug.html');
    final ten = _first(html, r'<h1[^>]*>\s*([^<]+?)\s*</h1>') ?? slug;
    String? poster = _first(
        html, r'<img[^>]+class="[^"]*lazy[^"]*"[^>]+data-original="([^"]+)"');
    poster ??= _first(html, r'property="og:image"\s+content="([^"]+)"');
    final tap = RegExp(r'href="(?:https?://animetvn\.gay)?(/xem-phim/f\d+-[^"]+\.html)"')
        .firstMatch(html)
        ?.group(1);
    return Film(
      filmId: filmId,
      slug: slug,
      ten: ten,
      poster: poster,
      tapDauUrl: tap == null ? null : '$kBase$tap',
    );
  }

  // 3. EPISODES
  Future<List<Episode>> episodes(String epUrl) async {
    String path = epUrl;
    if (path.startsWith('http')) {
      path = path.substring(path.indexOf('animetvn.gay') + 'animetvn.gay'.length);
    }
    if (!path.startsWith('/')) path = '/$path';
    final html = await _get(path);
    final re = RegExp(
        r'<a id="ep_(\d+)"[^>]*class="tapphim[^"]*"[^>]*href="[^"]*?(/xem-phim/[^"]+)"[^>]*?data-title="([^"]*)"[^>]*>\s*([^<]*?)\s*</a>');
    final out = <Episode>[];
    final seen = <String>{};
    for (final m in re.allMatches(html)) {
      final epid = m.group(1)!;
      if (!seen.add(epid)) continue;
      out.add(Episode(
        epid: epid,
        soTap: m.group(4)!.trim(),
        title: m.group(3) ?? '',
        url: '$kBase${m.group(2)}',
      ));
    }
    out.sort((a, b) => _so(a.soTap).compareTo(_so(b.soTap)));
    return out;
  }

  double _so(String label) {
    final m = RegExp(r'^(\d+(?:\.\d+)?)').firstMatch(label);
    return m == null ? 99999 : double.parse(m.group(1)!);
  }

  // 4. SERVERS
  Future<List<ServerEntry>> servers(String epid, String referer) async {
    final d = await _post('/ajax/getExtraLinks', {'epid': epid}, referer);
    final map = d is Map ? d : jsonDecode(d.toString());
    final links = (map['links'] as List?) ?? [];
    return links
        .map((e) => ServerEntry(
              id: e['id'].toString(),
              name: e['name']?.toString() ?? '',
              link: e['link'].toString(),
            ))
        .toList();
  }

  Future<String?> serverUrl(ServerEntry srv, String referer) async {
    final d = await _post(
        '/ajax/getExtraLink', {'id': srv.id, 'link': srv.link}, referer);
    final map = d is Map ? d : jsonDecode(d.toString());
    return map['link']?.toString();
  }

  String? _first(String html, String pat) {
    final m = RegExp(pat, dotAll: true).firstMatch(html);
    return m?.group(1)?.trim();
  }
}
