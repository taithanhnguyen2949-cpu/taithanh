import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api/animetvn_api.dart';
import '../models/models.dart';
import 'player_screen.dart';

class FilmScreen extends StatefulWidget {
  final AnimeTVNApi api;
  final Film film;
  const FilmScreen({super.key, required this.api, required this.film});

  @override
  State<FilmScreen> createState() => _FilmScreenState();
}

class _FilmScreenState extends State<FilmScreen> {
  late Film film;
  List<Episode> episodes = [];
  bool loading = true;
  String? err;

  @override
  void initState() {
    super.initState();
    film = widget.film;
    _load();
  }

  Future<void> _load() async {
    try {
      final f = await widget.api.film(film.filmId, film.slug);
      film = f;
      if (f.tapDauUrl != null) {
        episodes = await widget.api.episodes(f.tapDauUrl!);
      }
      setState(() => loading = false);
    } catch (e) {
      setState(() {
        loading = false;
        err = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(film.ten)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : err != null
              ? Center(child: Text('Lỗi: $err'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: film.poster == null
                                ? Container(
                                    width: 110,
                                    height: 160,
                                    color: Colors.white10,
                                    child: const Icon(Icons.movie))
                                : CachedNetworkImage(
                                    imageUrl: film.poster!,
                                    width: 110,
                                    height: 160,
                                    fit: BoxFit.cover,
                                  ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(film.ten,
                                    style: const TextStyle(
                                        fontSize: 20, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                Text('${episodes.length} tập',
                                    style: TextStyle(
                                        color: Colors.white.withOpacity(0.6))),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text('Danh sách tập',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.1,
                        ),
                        itemCount: episodes.length,
                        itemBuilder: (ctx, i) {
                          final ep = episodes[i];
                          return Material(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => Navigator.push(
                                ctx,
                                MaterialPageRoute(
                                  builder: (_) => PlayerScreen(
                                    api: widget.api,
                                    episode: ep,
                                    filmTitle: film.ten,
                                    allEpisodes: episodes,
                                  ),
                                ),
                              ),
                              child: Center(
                                child: Text(ep.soTap,
                                    style: const TextStyle(
                                        fontSize: 13, fontWeight: FontWeight.w600)),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
    );
  }
}
