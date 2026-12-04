import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ModernBottomNav extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onAddPressed;
  final ValueChanged<int>? onQuickAddPressed;

  const ModernBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onAddPressed,
    this.onQuickAddPressed,
  });

  @override
  State<ModernBottomNav> createState() => _ModernBottomNavState();
}

class _ModernBottomNavState extends State<ModernBottomNav>
    with SingleTickerProviderStateMixin {
  final LayerLink _fabLink = LayerLink();
  OverlayEntry? _speedDialOverlay;
  late final AnimationController _dialController;
  late final Animation<double> _dialAnim;
  bool _isDialOpen = false;

  @override
  void initState() {
    super.initState();
    _dialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _dialAnim = CurvedAnimation(
      parent: _dialController,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void dispose() {
    _removeOverlayImmediate();
    _dialController.dispose();
    super.dispose();
  }

  void _removeOverlayImmediate() {
    _speedDialOverlay?.remove();
    _speedDialOverlay = null;
    _isDialOpen = false;
  }

  Future<void> _closeSpeedDial() async {
    if (!_isDialOpen) return;
    setState(() => _isDialOpen = false);
    await _dialController.reverse();
    _speedDialOverlay?.remove();
    _speedDialOverlay = null;
  }

  void _openSpeedDial() {
    if (_isDialOpen) {
      _closeSpeedDial();
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isDialOpen = true);

    _speedDialOverlay = OverlayEntry(
      builder: (overlayContext) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;

        return Stack(
          children: [
            // Tap-outside backdrop
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeSpeedDial,
                child: AnimatedBuilder(
                  animation: _dialController,
                  builder: (_, _) => Container(
                    color: Colors.black.withValues(
                      alpha: (isDark ? 0.45 : 0.22) * _dialController.value,
                    ),
                  ),
                ),
              ),
            ),
            // Fanned quick-action pills anchored above center + button
            CompositedTransformFollower(
              link: _fabLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.topCenter,
              followerAnchor: Alignment.bottomCenter,
              offset: const Offset(0, -14),
              child: Material(
                color: Colors.transparent,
                child: AnimatedBuilder(
                  animation: _dialAnim,
                  builder: (ctx, child) {
                    final t = _dialAnim.value.clamp(0.0, 1.2);
                    return Opacity(
                      opacity: _dialController.value.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, (1 - _dialController.value) * 18),
                        child: Transform.scale(
                          scale: 0.75 + (0.25 * t),
                          alignment: Alignment.bottomCenter,
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Arc row: Expense (left), Income (center-top), Transfer (right)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Transform.translate(
                            offset: const Offset(0, 8),
                            child: _buildSpeedDialChip(
                              context: context,
                              label: 'Expense',
                              icon: Icons.arrow_upward_rounded,
                              color: theme.colorScheme.error,
                              typeIndex: 0,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildSpeedDialChip(
                            context: context,
                            label: 'Income',
                            icon: Icons.arrow_downward_rounded,
                            color: Colors.green,
                            typeIndex: 1,
                          ),
                          const SizedBox(width: 8),
                          Transform.translate(
                            offset: const Offset(0, 8),
                            child: _buildSpeedDialChip(
                              context: context,
                              label: 'Transfer',
                              icon: Icons.sync_alt_rounded,
                              color: theme.colorScheme.primary,
                              typeIndex: 2,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_speedDialOverlay!);
    _dialController.forward(from: 0.0);
  }

  Widget _buildSpeedDialChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
    required int typeIndex,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () async {
        HapticFeedback.selectionClick();
        await _closeSpeedDial();
        if (widget.onQuickAddPressed != null) {
          widget.onQuickAddPressed!(typeIndex);
        } else {
          widget.onAddPressed();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(
            alpha: isDark ? 0.94 : 0.98,
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.45), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.14),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(icon, size: 14, color: color),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      bottom: true,
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color:
                      (isDark
                              ? theme.colorScheme.surfaceContainerHighest
                              : theme.colorScheme.surfaceContainerLow)
                          .withValues(alpha: isDark ? 0.88 : 0.92),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.10)
                        : Colors.black.withValues(alpha: 0.07),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildNavItem(
                      context,
                      0,
                      Icons.space_dashboard_rounded,
                      Icons.space_dashboard_outlined,
                      'Home',
                    ),
                    _buildNavItem(
                      context,
                      1,
                      Icons.receipt_rounded,
                      Icons.receipt_outlined,
                      'Records',
                    ),
                    _buildNavItem(
                      context,
                      2,
                      Icons.account_balance_wallet_rounded,
                      Icons.account_balance_wallet_outlined,
                      'Accounts',
                    ),
                    const SizedBox(width: 4),
                    _buildCenterFab(context, theme),
                    const SizedBox(width: 4),
                    _buildNavItem(
                      context,
                      3,
                      Icons.donut_large_rounded,
                      Icons.donut_large_outlined,
                      'Budgets',
                    ),
                    _buildNavItem(
                      context,
                      4,
                      Icons.leaderboard_rounded,
                      Icons.leaderboard_outlined,
                      'Analytics',
                    ),
                    _buildNavItem(
                      context,
                      5,
                      Icons.auto_awesome_rounded,
                      Icons.auto_awesome_outlined,
                      'Insights',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    int index,
    IconData activeIcon,
    IconData inactiveIcon,
    String label,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isSelected = widget.selectedIndex == index;
    final color = isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.58);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_isDialOpen) _closeSpeedDial();
          if (!isSelected) {
            HapticFeedback.selectionClick();
            widget.onDestinationSelected(index);
          }
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? theme.colorScheme.surface : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary.withValues(alpha: 0.28)
                  : Colors.transparent,
              width: 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.30 : 0.06,
                      ),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  isSelected ? activeIcon : inactiveIcon,
                  key: ValueKey(isSelected),
                  size: 20,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 8.5,
                    letterSpacing: 0.1,
                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterFab(BuildContext context, ThemeData theme) {
    return CompositedTransformTarget(
      link: _fabLink,
      child: GestureDetector(
        onTap: () {
          if (_isDialOpen) {
            _closeSpeedDial();
            return;
          }
          HapticFeedback.heavyImpact();
          widget.onAddPressed();
        },
        onLongPress: _openSpeedDial,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary,
                theme.colorScheme.primary.withBlue(255).withRed(100),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(9),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withValues(
                  alpha: _isDialOpen ? 0.5 : 0.32,
                ),
                blurRadius: _isDialOpen ? 14 : 10,
                spreadRadius: _isDialOpen ? 1.5 : 0.5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: AnimatedRotation(
            turns: _isDialOpen ? 0.125 : 0.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: Icon(
              Icons.add_rounded,
              color: theme.colorScheme.onPrimary,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
