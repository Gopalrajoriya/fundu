import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:badges/badges.dart' as badges;

import '../../features/cart/cart_provider.dart';
import '../theme/app_theme.dart';

class MainScaffold extends ConsumerWidget {
  final StatefulNavigationShell shell;
  const MainScaffold({super.key, required this.shell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartProvider).state.items.length;

    return Scaffold(
      backgroundColor: FD.bg,
      body: MediaQuery(
        // Add bottom padding equal to nav bar height so content is never hidden behind it
        data: MediaQuery.of(context).copyWith(
          padding: MediaQuery.of(context).padding.copyWith(
            bottom: MediaQuery.of(context).padding.bottom + 62,
          ),
        ),
        child: shell,
      ),
      bottomNavigationBar: _DarkBottomNav(
        currentIndex: shell.currentIndex,
        cartCount: cartCount,
        onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}

class _DarkBottomNav extends StatefulWidget {
  final int currentIndex;
  final int cartCount;
  final ValueChanged<int> onTap;

  const _DarkBottomNav({
    required this.currentIndex,
    required this.cartCount,
    required this.onTap,
  });

  @override
  State<_DarkBottomNav> createState() => _DarkBottomNavState();
}

class _DarkBottomNavState extends State<_DarkBottomNav>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 200));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  static const _items = [
    _NavItemData(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    _NavItemData(icon: Icons.shopping_bag_outlined, activeIcon: Icons.shopping_bag_rounded, label: 'Buy'),
    _NavItemData(icon: Icons.sell_outlined, activeIcon: Icons.sell_rounded, label: 'Sell'),
    _NavItemData(icon: Icons.build_outlined, activeIcon: Icons.build_rounded, label: 'Repair'),
    _NavItemData(icon: Icons.shopping_cart_outlined, activeIcon: Icons.shopping_cart_rounded, label: 'Cart', isCart: true),
  ];

  static const _activeGradients = [
    FD.primaryGrad,
    FD.buyGrad,
    FD.sellGrad,
    FD.repairGrad,
    FD.primaryGrad,
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.only(bottom: bottomPadding),
      decoration: BoxDecoration(
        color: FD.background,
        border: const Border(top: BorderSide(color: FD.border, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        height: 62,
        child: Row(
          children: List.generate(_items.length, (i) {
            final item = _items[i];
            final isActive = widget.currentIndex == i;
            return Expanded(
              child: _NavItem(
                data: item,
                isActive: isActive,
                gradient: _activeGradients[i],
                cartCount: item.isCart ? widget.cartCount : 0,
                onTap: () => widget.onTap(i),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isCart;

  const _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.isCart = false,
  });
}

class _NavItem extends StatefulWidget {
  final _NavItemData data;
  final bool isActive;
  final Gradient gradient;
  final int cartCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.data,
    required this.isActive,
    required this.gradient,
    required this.cartCount,
    required this.onTap,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 150));
    _scale = Tween<double>(begin: 1.0, end: 1.15)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(_NavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _ctrl.forward().then((_) => _ctrl.reverse());
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) => Transform.scale(
          scale: _scale.value,
          child: child,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: widget.isActive ? 44 : 36,
              height: widget.isActive ? 32 : 28,
              decoration: widget.isActive
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: widget.gradient,
                      boxShadow: [
                        BoxShadow(
                          color: FD.primary.withOpacity(0.25),
                          blurRadius: 10,
                          spreadRadius: -2,
                        ),
                      ],
                    )
                  : null,
              child: Center(
                child: widget.data.isCart && widget.cartCount > 0
                    ? badges.Badge(
                        showBadge: widget.cartCount > 0,
                        badgeContent: Text(
                          widget.cartCount.toString(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold),
                        ),
                        badgeStyle: const badges.BadgeStyle(
                            badgeColor: FD.error, padding: EdgeInsets.all(3)),
                        child: Icon(
                          widget.isActive
                              ? widget.data.activeIcon
                              : widget.data.icon,
                          size: 20,
                          color: widget.isActive ? Colors.white : FD.textMuted,
                        ),
                      )
                    : Icon(
                        widget.isActive
                            ? widget.data.activeIcon
                            : widget.data.icon,
                        size: 20,
                        color: widget.isActive ? Colors.white : FD.textMuted,
                      ),
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10,
                fontWeight:
                    widget.isActive ? FontWeight.w700 : FontWeight.w400,
                color: widget.isActive ? FD.textPrimary : FD.textMuted,
              ),
              child: Text(widget.data.label),
            ),
          ],
        ),
      ),
    );
  }
}
