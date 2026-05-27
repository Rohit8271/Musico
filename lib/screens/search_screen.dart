import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song_model.dart';
import '../providers/music_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/song_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final results = _query.isEmpty ? <SongModel>[] : provider.search(_query);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: AppColors.textPrimary),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TextField(
                        controller: _controller,
                        autofocus: true,
                        style: const TextStyle(color: AppColors.textPrimary),
                        cursorColor: AppColors.primary,
                        onChanged: (v) => setState(() => _query = v),
                        onSubmitted: provider.addSearch,
                        decoration: const InputDecoration(
                          hintText: 'Search songs, artists, albums…',
                          hintStyle: TextStyle(color: AppColors.textMuted),
                          prefixIcon:
                              Icon(Icons.search_rounded, color: AppColors.textMuted),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _query.isEmpty
                  ? _RecentSearches(
                      onTap: (q) {
                        _controller.text = q;
                        setState(() => _query = q);
                      },
                    )
                  : results.isEmpty
                      ? const Center(
                          child: Text('No results',
                              style:
                                  TextStyle(color: AppColors.textSecondary)),
                        )
                      : ListView.builder(
                          itemCount: results.length,
                          itemBuilder: (_, i) => SongTile(
                              song: results[i], queue: results),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentSearches extends StatelessWidget {
  final ValueChanged<String> onTap;
  const _RecentSearches({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final searches = provider.recentSearches;
    if (searches.isEmpty) {
      return const Center(
        child: Text('Search your music library',
            style: TextStyle(color: AppColors.textMuted)),
      );
    }
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Searches',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700)),
              GestureDetector(
                onTap: provider.clearSearches,
                child: const Text('Clear All',
                    style: TextStyle(
                        color: AppColors.primary, fontSize: 13)),
              ),
            ],
          ),
        ),
        ...searches.map(
          (q) => ListTile(
            leading:
                const Icon(Icons.history_rounded, color: AppColors.textSecondary),
            title: Text(q, style: const TextStyle(color: AppColors.textPrimary)),
            onTap: () => onTap(q),
          ),
        ),
      ],
    );
  }
}
