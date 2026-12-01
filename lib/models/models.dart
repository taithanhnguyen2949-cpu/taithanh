class Film {
  final String filmId;
  final String slug;
  final String ten;
  final String? poster;
  final String? tapDauUrl;
  Film({required this.filmId, required this.slug, required this.ten, this.poster, this.tapDauUrl});
}

class Episode {
  final String epid;
  final String soTap;
  final String title;
  final String url;
  Episode({required this.epid, required this.soTap, required this.title, required this.url});
}

class ServerEntry {
  final String id;
  final String name;
  final String link;
  ServerEntry({required this.id, required this.name, required this.link});
}

class VideoSource {
  final String url;
  final String label;
  final String type; // 'mp4' | 'm3u8'
  VideoSource({required this.url, required this.label, this.type = 'mp4'});
}
