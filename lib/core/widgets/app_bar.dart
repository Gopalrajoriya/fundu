import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:badges/badges.dart' as badges;

import '../../features/cart/cart_provider.dart';
import '../theme/app_theme.dart';

/// A reusable app bar for inner screens
class FunduAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool showCart;
  final bool showSearch;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const FunduAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showCart = false,
    this.showSearch = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartProvider).state.items.length;
    final extraActions = <Widget>[];

    if (showSearch) {
      extraActions.add(
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: () => context.push('/search'),
        ),
      );
    }
    if (showCart) {
      extraActions.add(
        badges.Badge(
          showBadge: cartCount > 0,
          badgeContent: Text(
            cartCount.toString(),
            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
          ),
          badgeStyle: const badges.BadgeStyle(badgeColor: FD.orange),
          child: IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => context.push('/cart'),
          ),
        ),
      );
    }
    if (actions != null) extraActions.addAll(actions!);

    return AppBar(
      backgroundColor: backgroundColor ?? FD.violet,
      foregroundColor: foregroundColor ?? Colors.white,
      elevation: 0,
      title: Text(title),
      actions: extraActions.isNotEmpty ? extraActions : null,
    );
  }
}
