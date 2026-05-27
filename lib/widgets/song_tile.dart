import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song_model.dart';
import '../providers/music_provider.dart';
import '../screens/album_detail_screen.dart';
import '../screens/artist_detail_screen.dart';
import '../theme/app_theme.dart';
import 'artwork.dart';

/// A row in any song list. The whole row plays the song within [queue];
/// the trailing menu opens contextual actions.
class SongTile extends StatelessWidget {
  final SongModel song;
  final List<SongModel> queue;
  final bool showMenu;

  const SongTile({
    super.key,
    required this.song,
    required this.queue,
    this.showMenu = true,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final isCurrent = provider.current?.id == song.id;

    return InkWell(
      onTap: () => provider.playSong(song, queue),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            SongArtwork(id: song.id, size: 50, radius: 12),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.songTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isCurrent ? AppColors.primary : AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${song.artistName}  ·  ${song.formattedDuration} mins',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _PlayBadge(active: isCurrent && provider.isPlaying),
            if (showMenu)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.more_vert_rounded,
                    color: AppColors.textSecondary, size: 22),
                onPressed: () => showSongOptions(context, song, queue),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlayBadge extends StatelessWidget {
  final bool active;
  const _PlayBadge({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
        shape: BoxShape.circle,
      ),
      child: Icon(
        active ? Icons.equalizer_rounded : Icons.play_arrow_rounded,
        color: Colors.white,
        size: 20,
      ),
    );
  }
}

/// Bottom sheet with contextual actions for a song.
void showSongOptions(BuildContext context, SongModel song, List<SongModel> queue) {
  final provider = context.read<MusicProvider>();
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (sheetCtx) {
      final isFav = provider.isFavorite(song.id);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Row(
                children: [
                  SongArtwork(id: song.id, size: 54, radius: 12),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(song.songTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16)),
                        const SizedBox(height: 4),
                        Text(song.artistName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.divider, height: 1),
            _option(sheetCtx, Icons.play_arrow_rounded, 'Play', () {
              Navigator.pop(sheetCtx);
              provider.playSong(song, queue);
            }),
            _option(
              sheetCtx,
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              isFav ? 'Remove from Favorites' : 'Add to Favorites',
              () {
                provider.toggleFavorite(song.id);
                Navigator.pop(sheetCtx);
              },
              iconColor: isFav ? AppColors.favorite : null,
            ),
            _option(sheetCtx, Icons.playlist_add_rounded, 'Add to Playlist', () {
              Navigator.pop(sheetCtx);
              showAddToPlaylist(context, song);
            }),
            _option(sheetCtx, Icons.album_rounded, 'Go to Album', () {
              Navigator.pop(sheetCtx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AlbumDetailScreen(album: song.albumName),
                ),
              );
            }),
            _option(sheetCtx, Icons.person_rounded, 'Go to Artist', () {
              Navigator.pop(sheetCtx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ArtistDetailScreen(artist: song.artistName),
                ),
              );
            }),
            _option(sheetCtx, Icons.info_outline_rounded, 'Details', () {
              Navigator.pop(sheetCtx);
              _showDetails(context, song);
            }),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

Widget _option(BuildContext context, IconData icon, String label, VoidCallback onTap,
    {Color? iconColor}) {
  return ListTile(
    leading: Icon(icon, color: iconColor ?? AppColors.textSecondary),
    title: Text(label,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 15)),
    onTap: onTap,
  );
}

/// Sheet to add a song to an existing or new playlist.
void showAddToPlaylist(BuildContext context, SongModel song) {
  final provider = context.read<MusicProvider>();
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (sheetCtx) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text('Add to playlist',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 17)),
            ),
            ListTile(
              leading: const Icon(Icons.add_rounded, color: AppColors.primary),
              title: const Text('New playlist',
                  style: TextStyle(color: AppColors.primary, fontSize: 15)),
              onTap: () async {
                final name = await _promptPlaylistName(sheetCtx);
                if (name != null && name.isNotEmpty) {
                  final p = provider.createPlaylist(name);
                  provider.addToPlaylist(p.id, song.id);
                }
                if (sheetCtx.mounted) Navigator.pop(sheetCtx);
              },
            ),
            ...provider.playlists.map(
              (p) => ListTile(
                leading: const Icon(Icons.queue_music_rounded,
                    color: AppColors.textSecondary),
                title: Text(p.name,
                    style: const TextStyle(
                        color: AppColors.textPrimary, fontSize: 15)),
                subtitle: Text('${p.songIds.length} songs',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
                onTap: () {
                  provider.addToPlaylist(p.id, song.id);
                  Navigator.pop(sheetCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Added to ${p.name}')),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

Future<String?> _promptPlaylistName(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surfaceLight,
      title: const Text('New playlist',
          style: TextStyle(color: AppColors.textPrimary)),
      content: TextField(
        controller: controller,
        autofocus: true,
        style: const TextStyle(color: AppColors.textPrimary),
        cursorColor: AppColors.primary,
        decoration: const InputDecoration(
          hintText: 'Playlist name',
          hintStyle: TextStyle(color: AppColors.textMuted),
          enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.divider)),
          focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.primary)),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: const Text('Create',
              style: TextStyle(color: AppColors.primary)),
        ),
      ],
    ),
  );
}

void _showDetails(BuildContext context, SongModel song) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Details',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 18)),
            const SizedBox(height: 16),
            _detailRow('Title', song.songTitle),
            _detailRow('Artist', song.artistName),
            _detailRow('Album', song.albumName),
            _detailRow('Duration', '${song.formattedDuration} mins'),
            _detailRow('File', song.data),
          ],
        ),
      ),
    ),
  );
}

Widget _detailRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(label,
              style: const TextStyle(
                  color: AppColors.textMuted, fontWeight: FontWeight.w600)),
        ),
        Expanded(
          child: Text(value,
              style: const TextStyle(color: AppColors.textPrimary)),
        ),
      ],
    ),
  );
}
