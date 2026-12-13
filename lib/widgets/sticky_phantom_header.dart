import 'package:flutter/material.dart';

import '../engine/sticky_header_engine.dart';
import 'section_header.dart';

class StickyPhantomHeader extends StatelessWidget {
  final ValueNotifier<PhantomHeaderData> state;
  final bool compact;
  final VoidCallback? onCompactToggle;
  final bool Function(String title)? compactFor;
  final void Function(String title)? onSectionCompactToggle;

  const StickyPhantomHeader({
    super.key,
    required this.state,
    this.compact = false,
    this.onCompactToggle,
    this.compactFor,
    this.onSectionCompactToggle,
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
                compact: compactFor?.call(data.title!) ?? compact,
                onCompactToggle: onSectionCompactToggle == null
                    ? onCompactToggle
                    : () => onSectionCompactToggle!(data.title!),
              ),
            ),
          ),
        );
      },
    );
  }
}
