import 'package:flutter/material.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    this.pad = true,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final bool pad;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        pad ? BSpace.gutter : 0,
        0,
        pad ? BSpace.gutter : 0,
        BSpace.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(title, style: BType.title)),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(left: BSpace.sm, top: BSpace.xs, bottom: BSpace.xs),
                child: Text(
                  action!,
                  style: BType.label.copyWith(color: BColor.textMute, fontWeight: FontWeight.w500),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small all-caps label above a section, spaced like a magazine eyebrow.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.pad = true});
  final String text;
  final bool pad;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pad ? BSpace.gutter : 0),
      child: Text(text.toUpperCase(), style: BType.eyebrow),
    );
  }
}
