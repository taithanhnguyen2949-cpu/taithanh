import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api/animetvn_api.dart';
import '../models/models.dart';
import 'film_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final api = AnimeTVNApi();
  final _ctrl = TextEditingController();
  final _suggestions = <Film>[];
  bool _loading = false;

  static const _featured = ['one piece', 'naruto', 'jujutsu kaisen', 'demon slayer', 'attack on titan'];

  @override
  void initState() {
    super.initState();
    api.boot().catchError((_) {});
  }

  Future<void> _search() async {
    final k = _ctrl.text.trim();
    if (k.isEmpty) return;
    setState(() => _loading = true);
    final res = await api.searchFull(k);
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchScreen(api: api, query: k, initialResults: res),
      ),
    );
  }

  Future<void> _quickPick(String kw) async {
    setState(() {
      _loading = true;
      _ctrl.text = kw;
    });
    final res = await api.searchFull(kw);
    if (!mounted) return;
    setState(() => _loading = false);
    if (res.isNotEmpty) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => FilmScreen(api: api, film: res[0])));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('AnimeTVN',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Xem phim, không cần trình duyệt.',
                  style: TextStyle(color: Colors.white.withOpacity(0.55))),
              const SizedBox(height: 28),
              TextField(
                controller: _ctrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: 'Tìm phim… (one piece, naruto…)',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _loading
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2)))
                      : IconButton(
                          icon: const Icon(Icons.arrow_forward),
                          onPressed: _search),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 32),
              Text('Gợi ý',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withOpacity(0.9))),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _featured.map((k) {
                  return ActionChip(
                    label: Text(k),
                    onPressed: _loading ? null : () => _quickPick(k),
                    backgroundColor: Colors.white.withOpacity(0.05),
                    side: BorderSide(color: Colors.white.withOpacity(0.08)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 40),
              if (_suggestions.isNotEmpty) ...[
                const Text('Kết quả gần đây'),
                const SizedBox(height: 12),
                ..._suggestions.map((f) => ListTile(
                      title: Text(f.ten),
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => FilmScreen(api: api, film: f))),
                    )),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
