import 'package:flutter/material.dart';

import 'core/design/tokens.dart';
import 'core/design/theme.dart';
import 'core/design/type.dart';
import 'core/library/library_store.dart';
import 'core/player/controller.dart';
import 'features/browse_screen.dart';
import 'features/library_screen.dart';
import 'features/search_screen.dart';
import 'ui/mini_player.dart';
import 'ui/nav.dart';
import 'ui/pressable.dart';

class BashrafApp extends StatelessWidget {
  const BashrafApp({super.key, required this.controller, required this.library});

  final PlayerController controller;
  final Library library;

  @override
  Widget build(BuildContext context) {
    return LibraryScope(
      library: library,
      child: PlayerScope(
        controller: controller,
        child: MaterialApp(
          title: 'Bashraf',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: const RootShell(),
        ),
      ),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);

    return Scaffold(
      backgroundColor: BColor.ink,
      body: IndexedStack(
        index: _tab,
        children: [
          BrowseScreen(onSearch: () => setState(() => _tab = 1)),
          const SearchScreen(),
          const LibraryScreen(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MiniPlayer(onOpen: () => openPlayer(context)),
          _TabBar(
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
            hasTrack: player.hasTrack,
          ),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onChanged, required this.hasTrack});

  final int index;
  final ValueChanged<int> onChanged;
  final bool hasTrack;

  static const _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.search_rounded, Icons.search_rounded, 'Search'),
    (Icons.library_music_outlined, Icons.library_music_rounded, 'Library'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BColor.ink,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: BSize.navBar,
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++) _tab(i, _tabs[i]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(int i, (IconData, IconData, String) tab) {
    final active = index == i;
    return Expanded(
      child: Semantics(
        container: true,
        button: true,
        selected: active,
        label: tab.$3,
        excludeSemantics: true,
        child: Pressable(
        haptic: false,
        scale: 0.97,
        onTap: () => onChanged(i),
        child: Center(
          child: SizedBox(
            height: 50,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(active ? tab.$2 : tab.$1,
                    size: 24, color: active ? BColor.text : BColor.textMute),
                const SizedBox(height: 4),
                Text(
                  tab.$3,
                  style: BType.key.copyWith(
                    color: active ? BColor.text : BColor.textMute,
                    fontSize: 11,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}
