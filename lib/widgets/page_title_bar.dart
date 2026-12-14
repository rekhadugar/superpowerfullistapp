import 'package:flutter/material.dart';

import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import 'app_back_button.dart';
import 'list_picker_flight.dart';

/// The rectangular title plate used on the open list.
class TitlePlate extends StatelessWidget {
  final Widget child;
  final bool listPickerHeader;

  const TitlePlate({
    super.key,
    required this.child,
    this.listPickerHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final geometry = FluidGeometry(MediaQuery.textScalerOf(context).scale(1));
    final plate = DecoratedBox(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(geometry.listTitleBarRadius),
        boxShadow: AppSurfaces.plate(theme.brightness),
      ),
      child: SizedBox(
        height: geometry.listTitleBarHeight,
        width: double.infinity,
        child: child,
      ),
    );
    if (!listPickerHeader) return plate;
    return ListPickerHeaderHide(child: plate);
  }
}

/// A page title in that same plate, centered between the side controls.
class PageTitleBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  /// Replaces the centered title. Used while quick add owns the plate.
  final Widget? titleChild;
  final Widget? leading;
  final Widget? trailing;
  final bool implyBack;
  final PreferredSizeWidget? bottom;
  final bool listPickerHeader;
  final Key? plateKey;

  const PageTitleBar({
    super.key,
    required this.title,
    this.titleChild,
    this.leading,
    this.trailing,
    this.implyBack = true,
    this.bottom,
    this.listPickerHeader = false,
    this.plateKey,
  });

  @override
  Size get preferredSize {
    final below = bottom?.preferredSize.height ?? 0;
    return Size.fromHeight(kToolbarHeight + below);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final geometry = FluidGeometry(MediaQuery.textScalerOf(context).scale(1));
    final back = leading ??
        (implyBack && Navigator.canPop(context)
            ? AppBackButton(onPressed: () => Navigator.pop(context))
            : const SizedBox.shrink());

    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsets.only(top: top),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: kToolbarHeight,
              child: CustomMultiChildLayout(
                delegate: _TitleBarDelegate(geometry.listTitleBarHeight),
                children: [
                  LayoutId(id: _TitleBarDelegate.lead, child: back),
                  LayoutId(
                    id: _TitleBarDelegate.plate,
                    child: TitlePlate(
                      key: plateKey,
                      listPickerHeader: listPickerHeader,
                      child: titleChild ??
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppConstants.horizontalPadding),
                            child: Center(
                              child: Text(
                                title,
                                style: theme.textTheme.titleLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                    ),
                  ),
                  LayoutId(id: _TitleBarDelegate.tail, child: trailing ?? const SizedBox.shrink()),
                ],
              ),
            ),
            ?bottom,
          ],
        ),
      ),
    );
  }
}

class _TitleBarDelegate extends MultiChildLayoutDelegate {
  final double plateHeight;

  _TitleBarDelegate(this.plateHeight);

  static const lead = 'lead';
  static const tail = 'tail';
  static const plate = 'plate';

  @override
  void performLayout(Size size) {
    final leadSize = layoutChild(lead, BoxConstraints.loose(size));
    final tailSize = layoutChild(tail, BoxConstraints.loose(size));
    final side = leadSize.width > tailSize.width ? leadSize.width : tailSize.width;
    final plateWidth = (size.width - side * 2).clamp(0.0, size.width);
    layoutChild(plate, BoxConstraints.tightFor(width: plateWidth, height: plateHeight));
    positionChild(plate, Offset(side, (size.height - plateHeight) / 2));
    positionChild(lead, Offset(0, (size.height - leadSize.height) / 2));
    positionChild(tail, Offset(size.width - tailSize.width, (size.height - tailSize.height) / 2));
  }

  @override
  bool shouldRelayout(covariant _TitleBarDelegate oldDelegate) {
    return oldDelegate.plateHeight != plateHeight;
  }
}
