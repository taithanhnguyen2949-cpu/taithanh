import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import '../api/animetvn_api.dart';
import '../api/video_resolver.dart';
import '../models/models.dart';

class PlayerScreen extends StatefulWidget {
  final AnimeTVNApi api;
  final Episode episode;
  final String filmTitle;
  final List<Episode> allEpisodes;
  const PlayerScreen({
    super.key,
    required this.api,
    required this.episode,
    required this.filmTitle,
    required this.allEpisodes,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Player player = Player();
  late final VideoController controller = VideoController(player);
  List<ServerEntry> servers = [];
  ServerEntry? selectedServer;
  List<VideoSource> sources = [];
  VideoSource? selectedSource;
  String status = 'Đang lấy danh sách server…';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
    ]);
    _loadServers();
  }

  @override
  void dispose() {
    player.dispose();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    super.dispose();
  }

  Future<void> _loadServers() async {
    try {
      final svs = await widget.api.servers(widget.episode.epid, widget.episode.url);
      if (svs.isEmpty) {
        setState(() {
          loading = false;
          status = 'Không có server nào cho tập này.';
        });
        return;
      }
      setState(() {
        servers = svs;
        selectedServer = svs.firstWhere(
          (s) => s.name.toUpperCase().contains('HYD'),
          orElse: () => svs.first,
        );
      });
      await _resolveSelected();
    } catch (e) {
      setState(() {
        loading = false;
        status = 'Lỗi lấy server: $e';
      });
    }
  }

  Future<void> _resolveSelected() async {
    final srv = selectedServer;
    if (srv == null) return;
    setState(() {
      loading = true;
      status = 'Đang resolve ${srv.name}…';
      sources = [];
      selectedSource = null;
    });
    final r = await VideoResolver.resolve(
      api: widget.api,
      srv: srv,
      referer: widget.episode.url,
    );
    if (!mounted) return;
    if (!r.ok) {
      setState(() {
        loading = false;
        status = r.error ?? 'Không resolve được';
      });
      return;
    }
    setState(() {
      sources = r.sources;
      selectedSource = r.sources.first;
      loading = false;
      status = '';
    });
    await _play();
  }

  Future<void> _play() async {
    final src = selectedSource;
    if (src == null) return;
    await player.open(Media(src.url));
  }

  Future<void> _switchServer(ServerEntry s) async {
    setState(() => selectedServer = s);
    await _resolveSelected();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(
          '${widget.filmTitle} — tập ${widget.episode.soTap}',
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          if (sources.isNotEmpty)
            PopupMenuButton<VideoSource>(
              icon: const Icon(Icons.hd),
              tooltip: 'Chất lượng',
              onSelected: (s) {
                setState(() => selectedSource = s);
                _play();
              },
              itemBuilder: (_) => sources
                  .map((s) => PopupMenuItem(
                        value: s,
                        child: Text('${s.label} (${s.type})'),
                      ))
                  .toList(),
            ),
        ],
      ),
      body: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Video(controller: controller),
                if (loading || status.isNotEmpty)
                  Container(
                    color: Colors.black.withOpacity(0.75),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (loading) const CircularProgressIndicator(),
                            const SizedBox(height: 14),
                            Text(status, textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                const Text('Server',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: servers.map((s) {
                    final sel = s.id == selectedServer?.id;
                    return ChoiceChip(
                      label: Text(s.name),
                      selected: sel,
                      onSelected: (_) => _switchServer(s),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                if (sources.isNotEmpty) ...[
                  const Text('Nguồn phát',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  ...sources.map((s) => ListTile(
                        dense: true,
                        title: Text('${s.label} — ${s.type}'),
                        subtitle: Text(s.url,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: Icon(
                            s == selectedSource ? Icons.check : Icons.play_arrow),
                        onTap: () {
                          setState(() => selectedSource = s);
                          _play();
                        },
                      )),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
