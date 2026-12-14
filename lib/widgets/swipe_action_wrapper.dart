import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:provider/provider.dart';
import '../engine/swipe_reverse.dart';
import '../providers/list_provider.dart';
import '../theme/app_theme.dart';
import '../theme/app_constants.dart';

class SwipeActionWrapper extends StatefulWidget {
  final Widget child;
  final String itemId;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCheckout;
  final bool requireConfirm;
  final bool isBatchModeActive;
  final bool isCompletedScreen;

  // NEW: Custom overrides for the left swipe action
  final Color menuColor;
  final IconData menuIcon;
  final String menuLabel;

  const SwipeActionWrapper({
    super.key,
    required this.child,
    required this.itemId,
    required this.onEdit,
    required this.onDelete,
    required this.onCheckout,
    this.requireConfirm = true,
    this.isBatchModeActive = false,
    this.isCompletedScreen = false,
    this.menuColor = AppColors.destructiveAction,
    this.menuIcon = Icons.delete_outline,
    this.menuLabel = 'Tap To Delete',
  });

  @override
  State<SwipeActionWrapper> createState() => _SwipeActionWrapperState();
}

class _SwipeActionWrapperState extends State<SwipeActionWrapper> with TickerProviderStateMixin {
  late AnimationController _offsetController;
  late AnimationController _confirmController;
  late Animation<double> _confirmAnimation;

  double _rawDragDistance = 0.0;
  double _currentVisualOffset = 0.0;

  bool _isExecutingAction = false;
  bool _isConfirmingDelete = false;
  int _lockedSide = 0;
  bool _startedOnMenu = false;
  int _motionToken = 0;

  ListProvider? _provider;

  double get _menuSnapWidth => MediaQuery.of(context).size.width * AppPhysics.menuWidth;
  double get _checkoutThreshold => MediaQuery.of(context).size.width * AppPhysics.checkoutThreshold;

  @override
  void initState() {
    super.initState();

    _offsetController = AnimationController.unbounded(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _offsetController.addListener(_onOffsetTick);

    _confirmController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _confirmAnimation = CurvedAnimation(parent: _confirmController, curve: Curves.easeOutQuart);
    _confirmController.addListener(() {
      setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newProvider = Provider.of<ListProvider>(context, listen: false);
    if (_provider != newProvider) {
      _provider?.openSwipeItemId.removeListener(_onGlobalStateChanged);
      _provider = newProvider;
      _provider?.openSwipeItemId.addListener(_onGlobalStateChanged);
    }
  }

  @override
  void didUpdateWidget(SwipeActionWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isBatchModeActive && !oldWidget.isBatchModeActive) {
      if (_currentVisualOffset != 0.0) {
        _forceCloseMenu();
      }
    }
  }

  @override
  void dispose() {
    _provider?.openSwipeItemId.removeListener(_onGlobalStateChanged);
    _offsetController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _onOffsetTick() {
    if (!mounted) return;
    setState(() => _currentVisualOffset = _offsetController.value);
  }

  void _finishAtRest() {
    _offsetController.value = 0.0;
    _currentVisualOffset = 0.0;
    _lockedSide = 0;
    if (_provider?.openSwipeItemId.value == widget.itemId) {
      _provider?.openSwipeItemId.value = null;
    }
    if (mounted) setState(() {});
  }

  void _onGlobalStateChanged() {
    if (_provider?.openSwipeItemId.value != widget.itemId && _currentVisualOffset != 0.0) {
      _snapTo(0.0, 0.0);
    }
  }

  void _forceCloseMenu() {
    if (_offsetController.isAnimating) _offsetController.stop();
    _offsetController.value = 0.0;
    _currentVisualOffset = 0.0;
    _isConfirmingDelete = false;
    _isExecutingAction = false;
    if (_provider?.openSwipeItemId.value == widget.itemId) {
      _provider?.openSwipeItemId.value = null;
    }
  }

  void _onDragStart(DragStartDetails details) {
    if (widget.isBatchModeActive) return;

    if (_provider?.editItemId != null) {
      _provider?.setEditItem(null);
    }

    _motionToken++;
    if (_offsetController.isAnimating) {
      _offsetController.stop();
    }

    _provider?.openSwipeItemId.value = widget.itemId;

    if (_isConfirmingDelete) {
      setState(() {
        _isConfirmingDelete = false;
      });
      _confirmController.reverse();
    }

    _rawDragDistance = _currentVisualOffset;
    _lockedSide = 0;
    _startedOnMenu = _currentVisualOffset < 0;
    _rememberOpenSide(_currentVisualOffset);
  }

  void _rememberOpenSide(double offset) {
    if (_lockedSide != 0) return;
    if (_startedOnMenu) {
      if (SwipeReverse.combinedMenuEngaged(
        offset: offset,
        menuWidth: _menuSnapWidth,
        fraction: AppPhysics.menuReverseCloseFraction,
      )) {
        _lockedSide = -1;
      }
      return;
    }
    final fraction = AppPhysics.reverseCloseFraction;
    if (SwipeReverse.engaged(offset: offset, fullReveal: _checkoutThreshold, fraction: fraction) && offset > 0) {
      _lockedSide = 1;
    } else if (SwipeReverse.combinedMenuEngaged(
      offset: offset,
      menuWidth: _menuSnapWidth,
      fraction: AppPhysics.menuReverseCloseFraction,
    )) {
      _lockedSide = -1;
    }
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (widget.isBatchModeActive || _isExecutingAction) return;

    setState(() {
      _rawDragDistance += details.delta.dx;

      double calculatedOffset = 0.0;

      if (_rawDragDistance > 0) {
        if (_rawDragDistance <= _checkoutThreshold) {
          calculatedOffset = _rawDragDistance;
        } else {
          final overDrag = _rawDragDistance - _checkoutThreshold;
          calculatedOffset = _checkoutThreshold + (overDrag * AppPhysics.frictionYield);
        }
      } else {
        if (_rawDragDistance.abs() <= _menuSnapWidth) {
          calculatedOffset = _rawDragDistance;
        } else {
          final overDrag = _rawDragDistance.abs() - _menuSnapWidth;
          calculatedOffset = -(_menuSnapWidth + (overDrag * AppPhysics.frictionYield));
        }
      }

      _rememberOpenSide(calculatedOffset);
      final peek = _otherSidePeek();
      calculatedOffset = SwipeReverse.peekPastClosedEdge(
        lockedSide: _lockedSide,
        proposedOffset: calculatedOffset,
        peek: peek,
      );
      if (_lockedSide > 0 && calculatedOffset <= -peek) {
        _rawDragDistance = calculatedOffset;
      } else if (_lockedSide < 0 && calculatedOffset >= peek) {
        _rawDragDistance = calculatedOffset;
      }

      _offsetController.value = calculatedOffset;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (widget.isBatchModeActive || _isExecutingAction) return;

    final double velocity = details.primaryVelocity ?? 0.0;
    final double screenWidth = MediaQuery.of(context).size.width;
    final double projectedOffset = _currentVisualOffset + (velocity * AppPhysics.momentumMultiplier);

    if (SwipeReverse.blocksCheckout(
      lockedSide: _lockedSide,
      startedOnMenu: _startedOnMenu,
      velocity: velocity,
    )) {
      if (_lockedSide == -1) {
        _elasticClose();
      } else {
        _snapTo(0.0, velocity);
      }
      return;
    }

    // === RIGHT SWIPE (Checkout / Restore) ===
    if (_currentVisualOffset > 0 || _lockedSide == 1) {
      final double checkoutTriggerPoint = screenWidth * AppPhysics.checkoutThreshold;

      if (_lockedSide == 1 && velocity < 0) {
        _elasticClose();
      } else if (projectedOffset >= checkoutTriggerPoint && velocity >= 0) {
        _lockedSide = 0;
        _glideOffScreen(screenWidth, velocity, () {
          _forceCloseMenu();
          widget.onCheckout();
        });
      } else if (_lockedSide == 1) {
        _elasticClose();
      } else {
        _snapTo(0.0, velocity);
      }
      return;
    }

    // === LEFT SWIPE (Menu / Delete) ===
    final double deleteTriggerPoint = -(screenWidth * AppPhysics.swipeExecuteThreshold);
    final double menuTriggerPoint = -(_menuSnapWidth * 0.5);

    if (projectedOffset <= deleteTriggerPoint) {
      if (widget.requireConfirm) {
        setState(() => _isConfirmingDelete = true);
        _confirmController.forward();
        _snapTo(-_menuSnapWidth, velocity);
      } else {
        _glideOffScreen(-screenWidth, velocity, () {
          _forceCloseMenu();
          widget.onDelete();
        });
      }
    } else if (projectedOffset <= menuTriggerPoint) {
      _snapTo(-_menuSnapWidth, velocity);
    } else {
      _snapTo(0.0, velocity);
    }
  }

  double _otherSidePeek() {
    if (_lockedSide > 0) return _menuSnapWidth * AppPhysics.reversePeekFraction;
    if (_lockedSide < 0) return _checkoutThreshold * AppPhysics.reversePeekFraction;
    return 0;
  }

  void _elasticClose() {
    final peekDistance = _otherSidePeek();
    final peek = _lockedSide > 0 ? -peekDistance : peekDistance;
    if (_isConfirmingDelete) {
      setState(() => _isConfirmingDelete = false);
      _confirmController.reverse();
    }
    final token = ++_motionToken;
    _offsetController.animateTo(
      peek,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
    ).then((_) {
      if (!mounted || token != _motionToken) return;
      _offsetController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeIn,
      ).then((_) {
        if (!mounted || token != _motionToken) return;
        _finishAtRest();
      });
    });
  }

  void _snapTo(double targetOffset, double velocity) {
    if (targetOffset == 0.0 && _isConfirmingDelete) {
      setState(() => _isConfirmingDelete = false);
      _confirmController.reverse();
    }

    final token = ++_motionToken;
    final simulation = SpringSimulation(
      const SpringDescription(
        mass: AppPhysics.springMass,
        stiffness: AppPhysics.springStiffness,
        damping: AppPhysics.springDamping,
      ),
      _offsetController.value,
      targetOffset,
      velocity,
    );

    _offsetController.animateWith(simulation).then((_) {
      if (!mounted || token != _motionToken) return;
      _offsetController.value = targetOffset;
      _currentVisualOffset = targetOffset;
      if (targetOffset == 0.0) {
        _lockedSide = 0;
        if (_provider?.openSwipeItemId.value == widget.itemId) {
          _provider?.openSwipeItemId.value = null;
        }
      }
    });
  }

  void _glideOffScreen(double targetOffset, double velocity, VoidCallback onComplete) {
    setState(() => _isExecutingAction = true);

    if (targetOffset == 0.0 && _isConfirmingDelete) {
      setState(() => _isConfirmingDelete = false);
      _confirmController.reverse();
    }

    _offsetController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutSine,
    ).then((_) {
      onComplete();
      _offsetController.value = 0.0;
      if (mounted) {
        setState(() => _isExecutingAction = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double exposedWidth = _currentVisualOffset.abs();
    final bool isRightSwipe = _currentVisualOffset > 0;

    final double deleteSlotWidth = _menuSnapWidth * AppPhysics.deleteSlotRatio;
    final double editSlotWidth = _menuSnapWidth * AppPhysics.editSlotRatio;

    double baseDeleteWidth = 0.0;
    if (_isExecutingAction && !isRightSwipe) {
      baseDeleteWidth = exposedWidth;
    } else if (exposedWidth <= _menuSnapWidth) {
      baseDeleteWidth = exposedWidth * AppPhysics.deleteSlotRatio;
    } else {
      final double executeThresholdPixels = screenWidth * AppPhysics.swipeExecuteThreshold;
      final double distanceToThreshold = executeThresholdPixels - _menuSnapWidth;

      final double dynamicSwallowSpeed = distanceToThreshold > 0
          ? ((executeThresholdPixels - deleteSlotWidth) / distanceToThreshold)
          : 1.0;

      final double extraVisualDrag = exposedWidth - _menuSnapWidth;
      baseDeleteWidth = deleteSlotWidth + (extraVisualDrag * dynamicSwallowSpeed);
    }

    baseDeleteWidth = baseDeleteWidth.clamp(0.0, exposedWidth);
    final double deleteWidth = baseDeleteWidth + ((exposedWidth - baseDeleteWidth) * _confirmAnimation.value);

    final bool isCheckoutReady = _rawDragDistance >= _checkoutThreshold;
    final bool isMenuOpen = exposedWidth > 0.1;

    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            margin: const EdgeInsets.only(bottom: AppConstants.cardMargin),
            child: ClipRect(
              child: isRightSwipe
                  ? Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: exposedWidth,
                  child: Container(
                    // DYNAMIC: Blue for Restore, Green for Checkout
                    color: widget.isCompletedScreen ? AppColors.primaryAction : const Color(0xFF34C759),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 24.0,
                          top: 0,
                          bottom: 0,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedScale(
                                scale: isCheckoutReady ? 1.2 : 1.0,
                                duration: const Duration(milliseconds: 150),
                                child: Icon(
                                  // DYNAMIC ICON
                                    widget.isCompletedScreen ? Icons.restore : Icons.check_circle,
                                    color: Colors.white,
                                    size: 28.0
                                ),
                              ),
                              const SizedBox(width: 12.0),
                              AnimatedOpacity(
                                opacity: isCheckoutReady ? 1.0 : 0.6,
                                duration: const Duration(milliseconds: 150),
                                child: Text(
                                  // DYNAMIC LABEL
                                    widget.isCompletedScreen ? 'Restore' : 'Check Out',
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
                  : Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: exposedWidth,
                  child: Stack(
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (!_isExecutingAction && !_isConfirmingDelete) {
                            _forceCloseMenu();
                            widget.onEdit();
                          }
                        },
                        onHorizontalDragStart: _onDragStart,
                        onHorizontalDragUpdate: _onDragUpdate,
                        onHorizontalDragEnd: _onDragEnd,
                        behavior: HitTestBehavior.opaque,
                        child: ClipRect(
                          child: Container(
                            width: exposedWidth,
                            color: AppColors.primaryAction,
                            child: Stack(
                              children: [
                                Positioned(
                                  right: deleteSlotWidth + (editSlotWidth / 2) - 11.0,
                                  top: 0,
                                  bottom: 0,
                                  child: const Icon(Icons.edit_outlined, color: Colors.white, size: 22.0),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        width: deleteWidth,
                        child: GestureDetector(
                          onTap: () {
                            if (!_isExecutingAction) {
                              if (widget.requireConfirm && !_isConfirmingDelete) {
                                setState(() {
                                  _isConfirmingDelete = true;
                                });
                                _confirmController.forward();
                              } else {
                                setState(() {
                                  _isExecutingAction = true;
                                });
                                _forceCloseMenu();
                                widget.onDelete();
                              }
                            }
                          },
                          onHorizontalDragStart: _onDragStart,
                          onHorizontalDragUpdate: _onDragUpdate,
                          onHorizontalDragEnd: _onDragEnd,
                          behavior: HitTestBehavior.opaque,
                          child: ClipRect(
                            child: Container(
                              color: widget.menuColor, // FIXED: Dynamic Color
                              child: Stack(
                                children: [
                                  Positioned(
                                    right: (deleteSlotWidth / 2) - 12.0,
                                    top: 0,
                                    bottom: 0,
                                    child: Opacity(
                                      opacity: (1.0 - _confirmAnimation.value).clamp(0.0, 1.0),
                                      child: Icon(widget.menuIcon, color: Colors.white, size: 24.0), // FIXED: Dynamic Icon
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    top: 0,
                                    bottom: 0,
                                    width: exposedWidth,
                                    child: IgnorePointer(
                                      child: Opacity(
                                        opacity: _confirmAnimation.value.clamp(0.0, 1.0),
                                        child: Center(
                                          child: Text(
                                            widget.menuLabel, // FIXED: Dynamic Label
                                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        Transform.translate(
          offset: Offset(_currentVisualOffset, 0),
          child: GestureDetector(
            onHorizontalDragStart: _onDragStart,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            onTap: isMenuOpen ? () {
              _snapTo(0.0, 0.0);
              if (widget.itemId == _provider?.openSwipeItemId.value) {
                _provider?.openSwipeItemId.value = null;
              }
            } : null,
            behavior: HitTestBehavior.opaque,
            child: AbsorbPointer(
              absorbing: isMenuOpen,
              child: widget.child,
            ),
          ),
        ),
      ],
    );
  }
}