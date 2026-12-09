import 'package:flutter/material.dart';

import '../engine/sticky_header_engine.dart';
import 'section_header.dart';

class StickyPhantomHeader extends StatelessWidget {
  final ValueNotifier<PhantomHeaderData> state;
  final bool compact;
  final VoidCallback? onCompactToggle;

  const StickyPhantomHeader({
    super.key,
    required this.state,
    this.compact = false,
    this.onCompactToggle,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PhantomHeaderData>(
      valueListenable: state,
      builder: (context, data, child) {
        if (data.title == null) return const SizedBox.shrink();
        return Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: RepaintBoundary(
            child: Transform.translate(
              offset: Offset(0, data.yOffset),
              child: SectionHeader(
                title: data.title!,
                compact: compact,
                onCompactToggle: onCompactToggle,
              ),
            ),
          ),
        );
      },
    );
  }
}
