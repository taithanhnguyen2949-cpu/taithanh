import 'package:flutter/material.dart';
import '../api/animetvn_api.dart';
import '../models/models.dart';
import 'film_screen.dart';

class SearchScreen extends StatelessWidget {
  final AnimeTVNApi api;
  final String query;
  final List<Film> initialResults;
  const SearchScreen(
      {super.key, required this.api, required this.query, required this.initialResults});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('"$query" — ${initialResults.length} kết quả')),
      body: initialResults.isEmpty
          ? const Center(child: Text('Không tìm thấy phim nào.'))
          : ListView.builder(
              itemCount: initialResults.length,
              itemBuilder: (ctx, i) {
                final f = initialResults[i];
                return ListTile(
                  title: Text(f.ten),
                  subtitle: Text(f.slug),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                      ctx,
                      MaterialPageRoute(
                          builder: (_) => FilmScreen(api: api, film: f))),
                );
              },
            ),
    );
  }
}
