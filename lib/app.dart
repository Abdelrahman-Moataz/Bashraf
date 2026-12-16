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

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: BColor.ink,
        border: Border(top: BorderSide(color: BColor.lineSoft)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 46,
          child: Row(
            children: [
              _tab(0, 'Browse'),
              _tab(1, 'Search'),
              _tab(2, 'Library'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(int i, String label) {
    final active = index == i;
    return Expanded(
      child: Pressable(
        haptic: false,
        scale: 0.99,
        onTap: () => onChanged(i),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: active ? BColor.brass : Colors.transparent, width: 1),
            ),
          ),
          child: Text(
            label.toUpperCase(),
            style: BType.key.copyWith(
              color: active ? BColor.text : BColor.textFaint,
              letterSpacing: 2.2,
              fontSize: 10.5,
            ),
          ),
        ),
      ),
    );
  }
}
