import 'package:flutter/material.dart';

import '../engine/list_picker_transition.dart';

/// Applies one Lists-page pose. A hidden face ignores taps.
class ListPickerMotion extends StatelessWidget {
  final ListPickerPose pose;
  final Widget child;

  const ListPickerMotion({
    super.key,
    required this.pose,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    Widget page = child;
    if (pose.opacity < 1) {
      page = Opacity(opacity: pose.opacity, child: page);
    }
    if (pose.scale != 1 || pose.rotationY != 0) {
      page = Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, listPickerPerspective)
          ..rotateY(pose.rotationY)
          ..scaleByDouble(pose.scale, pose.scale, 1, 1),
        child: page,
      );
    }
    if (pose.translation != Offset.zero) {
      page = FractionalTranslation(translation: pose.translation, child: page);
    }
    return IgnorePointer(ignoring: pose.opacity == 0, child: page);
  }
}
