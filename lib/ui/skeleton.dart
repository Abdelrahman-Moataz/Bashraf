import 'package:flutter/material.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import 'catalogue.dart';
import 'pressable.dart';

/// Loading, drawn from the same parts as everything else: rules and plates
/// that fill in. Never a spinner.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});
  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: 0.28 + (_c.value * 0.34),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// A block of ink where something will be.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({super.key, this.width, this.height = 12, this.color});
  final double? width;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        color: color ?? BColor.surfaceHigh,
      );
}

/// A track-shaped row: index column, two lines, a duration.
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({super.key, this.art = false, this.index = true});
  final bool art;
  final bool index;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(BSpace.gutter, 3, BSpace.gutter, 3),
      child: Container(
          height: BSize.row,
          padding: const EdgeInsets.symmetric(horizontal: BSpace.md),
          decoration: BoxDecoration(
            color: BColor.surface,
            borderRadius: BorderRadius.circular(BRadius.lg),
          ),
          child: Row(
              children: [
                if (art)
                  const SkeletonBlock(width: BSize.rowArt, height: BSize.rowArt)
                else if (index)
                  const SizedBox(
                    width: 30,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SkeletonBlock(width: 14, height: 9),
                    ),
                  ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SkeletonBlock(width: 168, height: 12),
                      SizedBox(height: 6),
                      SkeletonBlock(width: 92, height: 8),
                    ],
                  ),
                ),
                const SkeletonBlock(width: 26, height: 9),
              ],
            ),
          ),
    );
  }
}

/// The page's own shape while its data is on the way.
class SkeletonPage extends StatelessWidget {
  const SkeletonPage({super.key, this.plate = true, this.rows = 8});
  final bool plate;
  final int rows;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Skeleton(
      child: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(BSpace.gutter, BSpace.md, BSpace.gutter, 0),
                    child: SkeletonBlock(width: 120, height: 22),
                  ),
                  const SizedBox(height: BSpace.md),
                  if (plate)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(BRadius.xl),
                        child: SkeletonBlock(width: w - BSpace.gutter * 2, height: w - BSpace.gutter * 2),
                      ),
                    ),
                  const SizedBox(height: BSpace.xl),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: BSpace.gutter),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBlock(width: 220, height: 22),
                        SizedBox(height: BSpace.md),
                        SkeletonBlock(width: 140, height: 9),
                      ],
                    ),
                  ),
                  const SizedBox(height: BSpace.xxl),
                  const Padding(
                    padding: EdgeInsets.only(left: BSpace.gutter),
                    child: Rule(),
                  ),
                ],
              ),
            ),
          ),
          SliverList.builder(
            itemCount: rows,
            itemBuilder: (context, i) => const SkeletonRow(),
          ),
        ],
      ),
    );
  }
}

/// A page with nothing on it, set as a ruled notice rather than an icon.
class RuledEmpty extends StatelessWidget {
  const RuledEmpty({
    super.key,
    required this.label,
    required this.title,
    required this.note,
    this.action,
    this.onAction,
  });

  final String label;
  final String title;
  final String note;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(BSpace.lg),
      decoration: BoxDecoration(
        color: BColor.surface,
        borderRadius: BorderRadius.circular(BRadius.lg),
      ),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: BType.key.copyWith(color: BColor.accent)),
        const SizedBox(height: BSpace.xs),
        Text(title, style: BType.title.copyWith(fontSize: 18)),
        const SizedBox(height: BSpace.xs),
        Text(note, style: BType.body.copyWith(color: BColor.textMute)),
        if (action != null) ...[
          const SizedBox(height: BSpace.md),
          Pressable(
            onTap: onAction,
            child: Text(
              action!,
              style: BType.label.copyWith(color: BColor.accent),
            ),
          ),
        ],
      ],
      ),
    );
  }
}
