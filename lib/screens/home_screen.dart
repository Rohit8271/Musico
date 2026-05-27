import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song_model.dart';
import '../providers/music_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/artwork.dart';
import '../widgets/section_header.dart';
import '../widgets/song_tile.dart';
import 'album_detail_screen.dart';
import 'artist_detail_screen.dart';
import 'song_list_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildTopBar(context),
              const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500),
                dividerColor: AppColors.divider,
                tabs: [
                  Tab(text: 'Suggested'),
                  Tab(text: 'Songs'),
                  Tab(text: 'Artists'),
                  Tab(text: 'Albums'),
                  Tab(text: 'Folders'),
                ],
              ),
              const Expanded(
                child: TabBarView(
                  children: [
                    _SuggestedTab(),
                    _SongsTab(),
                    _ArtistsTab(),
                    _AlbumsTab(),
                    _FoldersTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 6),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.music_note_rounded,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          const Text('Musico',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800)),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.search_rounded, color: AppColors.textPrimary),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchScreen())),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Suggested
// ---------------------------------------------------------------------------
class _SuggestedTab extends StatelessWidget {
  const _SuggestedTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    if (provider.rawSongs.isEmpty) return const _EmptyLibrary();

    final recent = provider.recentlyPlayed;
    final mostPlayed = provider.mostPlayed;
    final artists = provider.artistMap.keys.toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (recent.isNotEmpty) ...[
          SectionHeader(
            title: 'Recently Played',
            onSeeAll: () => _openList(context, 'Recently Played', recent),
          ),
          _HorizontalCards(songs: recent),
        ],
        SectionHeader(
          title: 'Artists',
          onSeeAll: () => DefaultTabController.of(context).animateTo(2),
        ),
        _ArtistStrip(artists: artists.take(12).toList()),
        SectionHeader(
          title: mostPlayed.isNotEmpty ? 'Most Played' : 'All Songs',
          onSeeAll: () => DefaultTabController.of(context).animateTo(1),
        ),
        _HorizontalCards(
          songs: mostPlayed.isNotEmpty
              ? mostPlayed
              : provider.songs.take(15).toList(),
        ),
      ],
    );
  }

  void _openList(BuildContext context, String title, List<SongModel> songs) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SongListScreen(title: title, songs: songs)),
    );
  }
}

class _HorizontalCards extends StatelessWidget {
  final List<SongModel> songs;
  const _HorizontalCards({required this.songs});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<MusicProvider>();
    return SizedBox(
      height: 188,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: songs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) {
          final song = songs[i];
          return GestureDetector(
            onTap: () => provider.playSong(song, songs),
            child: SizedBox(
              width: 130,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SongArtwork(id: song.id, size: 130, radius: 16),
                  const SizedBox(height: 8),
                  Text(song.songTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(song.artistName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11.5)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ArtistStrip extends StatelessWidget {
  final List<String> artists;
  const _ArtistStrip({required this.artists});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<MusicProvider>();
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: artists.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (_, i) {
          final artist = artists[i];
          final songs = provider.artistMap[artist] ?? [];
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => ArtistDetailScreen(artist: artist)),
            ),
            child: SizedBox(
              width: 84,
              child: Column(
                children: [
                  SongArtwork(
                    id: songs.isNotEmpty ? songs.first.id : 0,
                    size: 78,
                    circular: true,
                  ),
                  const SizedBox(height: 8),
                  Text(artist,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Songs
// ---------------------------------------------------------------------------
class _SongsTab extends StatelessWidget {
  const _SongsTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final songs = provider.songs;
    if (songs.isEmpty) return const _EmptyLibrary();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 16, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${songs.length} songs',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13)),
              GestureDetector(
                onTap: () => _showSortSheet(context, provider),
                child: Row(
                  children: [
                    Text(provider.sort.label,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    Icon(
                        provider.sortAscending
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded,
                        color: AppColors.primary,
                        size: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: songs.length,
            itemBuilder: (_, i) => SongTile(song: songs[i], queue: songs),
          ),
        ),
      ],
    );
  }

  void _showSortSheet(BuildContext context, MusicProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Sort by',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
            ),
            for (final s in SongSort.values)
              ListTile(
                title: Text(s.label,
                    style: const TextStyle(color: AppColors.textPrimary)),
                trailing: provider.sort == s
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  provider.setSort(s);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Artists
// ---------------------------------------------------------------------------
class _ArtistsTab extends StatelessWidget {
  const _ArtistsTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final map = provider.artistMap;
    final artists = map.keys.toList()..sort();
    if (artists.isEmpty) return const _EmptyLibrary();

    return ListView.builder(
      itemCount: artists.length,
      itemBuilder: (_, i) {
        final artist = artists[i];
        final songs = map[artist]!;
        final albumCount =
            songs.map((s) => s.albumName).toSet().length;
        return ListTile(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => ArtistDetailScreen(artist: artist)),
          ),
          leading: SongArtwork(id: songs.first.id, size: 50, circular: true),
          title: Text(artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          subtitle: Text('$albumCount albums  ·  ${songs.length} songs',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          trailing: const Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Albums
// ---------------------------------------------------------------------------
class _AlbumsTab extends StatelessWidget {
  const _AlbumsTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final map = provider.albumMap;
    final albums = map.keys.toList()..sort();
    if (albums.isEmpty) return const _EmptyLibrary();

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 18,
        crossAxisSpacing: 16,
        childAspectRatio: 0.78,
      ),
      itemCount: albums.length,
      itemBuilder: (_, i) {
        final album = albums[i];
        final songs = map[album]!;
        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AlbumDetailScreen(album: album)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SongArtwork(
                    id: songs.first.id, size: double.infinity, radius: 16),
              ),
              const SizedBox(height: 8),
              Text(album,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
              Text('${songs.length} songs',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11.5)),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Folders
// ---------------------------------------------------------------------------
class _FoldersTab extends StatelessWidget {
  const _FoldersTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final map = provider.folderMap;
    final folders = map.keys.toList()..sort();
    if (folders.isEmpty) return const _EmptyLibrary();

    return ListView.builder(
      itemCount: folders.length,
      itemBuilder: (_, i) {
        final path = folders[i];
        final name = path.split('/').where((e) => e.isNotEmpty).last;
        final songs = map[path]!;
        return ListTile(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SongListScreen(title: name, songs: songs),
            ),
          ),
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.folder_rounded, color: AppColors.primary),
          ),
          title: Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          subtitle: Text('${songs.length} songs',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          trailing: const Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    final provider = context.read<MusicProvider>();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.library_music_outlined,
                size: 72, color: AppColors.textMuted),
            const SizedBox(height: 20),
            const Text('No music found',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'Grant audio permission and make sure you have\nmusic files on your device.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: provider.rescan,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Rescan'),
            ),
          ],
        ),
      ),
    );
  }
}
