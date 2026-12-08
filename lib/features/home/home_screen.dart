import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:carousel_slider/carousel_slider.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/animated_widgets.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_provider.dart';
import '../buy/buy_screen.dart';
import '../cart/cart_provider.dart';

// ─── Providers ────────────────────────────────────────────────────────────────

final homeBannersProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  try {
    final rows = await API.instance.select(
      'site_content',
      columns: '*',
      filters: [
        {'field': 'key', 'op': 'eq', 'value': 'hero_slides'}
      ],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      final items = rows[0]['items'];
      if (items is List) return items.cast<Map<String, dynamic>>();
    }
  } catch (_) {}
  return _fallbackSlides;
});

final featuredProductsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return API.instance.select(
    'products',
    columns: '*',
    filters: [
      {'field': 'is_approved', 'op': 'eq', 'value': true},
      {'field': 'is_featured', 'op': 'eq', 'value': true},
      {'field': 'category', 'op': 'eq', 'value': 'smartphone'},
    ],
    sort: {'field': 'updated_at', 'ascending': false},
    limit: 20,
  );
});

final reviewsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  try {
    return API.instance.select(
      'reviews',
      columns: '*',
      filters: [
        {'field': 'is_approved', 'op': 'eq', 'value': true}
      ],
      limit: 8,
    );
  } catch (_) {
    return [];
  }
});

const _fallbackSlides = [
  {
    'title': 'Sell Old Phone',
    'subtitle': 'Get instant price at doorstep',
    'cta': 'Get Quote',
    'route': '/sell',
    'type': 'sell'
  },
  {
    'title': 'Buy Refurbished',
    'subtitle': 'Certified quality · 6M warranty',
    'cta': 'Shop Now',
    'route': '/buy',
    'type': 'buy'
  },
  {
    'title': 'Doorstep Repair',
    'subtitle': 'Expert tech in 30 minutes',
    'cta': 'Book Now',
    'route': '/repair',
    'type': 'repair'
  },
];

// ─── Home Screen ─────────────────────────────────────────────────────────────

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _bannerIdx = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final bannersAsync = ref.watch(homeBannersProvider);
    final featuredAsync = ref.watch(featuredProductsProvider);
    final reviewsAsync = ref.watch(reviewsProvider);

    return Scaffold(
      backgroundColor: FD.lightGrey,
      body: RefreshIndicator(
        color: FD.primary,
        backgroundColor: FD.background,
        onRefresh: () async {
          ref.invalidate(homeBannersProvider);
          ref.invalidate(featuredProductsProvider);
          ref.invalidate(reviewsProvider);
        },
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── App Bar ────────────────────────────────────────────────────
            SliverToBoxAdapter(child: _buildAppBar(context, user)),

            // ── Hero Banner ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: bannersAsync.when(
                data: (slides) => _buildHero(slides),
                loading: () => _buildHero(_fallbackSlides),
                error: (_, __) => _buildHero(_fallbackSlides),
              ),
            ),

            // ── Quick Actions ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 100),
                child: _buildQuickActions(context),
              ),
            ),

            // ── Stats ──────────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 200),
                child: _buildStats(),
              ),
            ),

            // ── Featured Products ──────────────────────────────────────────
            SliverToBoxAdapter(
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 300),
                child: Padding(
                  padding: const EdgeInsets.only(top: 28, bottom: 12),
                  child: SectionHeader(
                    title: 'Featured Phones',
                    subtitle: 'Certified · Warranty included',
                    actionLabel: 'See All',
                    onAction: () => context.go('/buy'),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: featuredAsync.when(
                data: (products) => products.isEmpty
                    ? const SizedBox.shrink()
                    : _buildFeaturedProducts(products),
                loading: () => _buildProductsShimmer(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),

            // ── Services ───────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 400),
                child: _buildServices(context),
              ),
            ),

            // ── Reviews ────────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: reviewsAsync.when(
                data: (reviews) => reviews.isEmpty
                    ? const SizedBox.shrink()
                    : FadeSlideIn(
                        delay: const Duration(milliseconds: 500),
                        child: _buildReviews(reviews),
                      ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  // ── App Bar ────────────────────────────────────────────────────────────────

  Widget _buildAppBar(BuildContext context, user) {
    final cartCount = ref.watch(cartProvider).state.items.length;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
        child: Row(
          children: [
            // Logo — rainbow gradient matching actual Fundu logo
            const _FunduLogo(),
            const Spacer(),
            // Search
            _IconBtn(
              icon: Icons.search_rounded,
              onTap: () => context.push('/search'),
            ),
            const SizedBox(width: 8),
            // Cart
            Stack(
              clipBehavior: Clip.none,
              children: [
                _IconBtn(
                  icon: Icons.shopping_cart_outlined,
                  onTap: () => context.go('/cart'),
                ),
                if (cartCount > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        gradient: FD.primaryGrad,
                        shape: BoxShape.circle,
                        border: Border.all(color: FD.lightGrey, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          '$cartCount',
                          style: const TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              color: Colors.white),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 8),
            // Avatar / Login
            GestureDetector(
              onTap: () => context.push(user != null ? '/profile' : '/login'),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: user != null ? FD.primaryGrad : null,
                  color: user != null ? null : FD.bgElevated,
                  border: Border.all(color: FD.borderGlass),
                ),
                child: Center(
                  child: user != null
                      ? Text(
                          user.initials,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white),
                        )
                      : const Icon(Icons.person_outline_rounded,
                          size: 18, color: FD.secondaryText),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Hero Banner ────────────────────────────────────────────────────────────

  Widget _buildHero(List<dynamic> slides) {
    // Use only slides with real Cloudinary images
    final validSlides = slides
        .where((s) =>
            (s as Map)['is_active'] != false &&
            ((s['image_mobile'] as String? ?? '').startsWith('http') ||
             (s['image'] as String? ?? '').startsWith('http')))
        .toList();
    final displaySlides = validSlides.isNotEmpty ? validSlides : slides;

    return Column(
      children: [
        CarouselSlider(
          options: CarouselOptions(
            height: 200,
            viewportFraction: 1.0,
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 4),
            autoPlayCurve: Curves.easeInOutCubic,
            enableInfiniteScroll: true,
            onPageChanged: (i, _) => setState(() => _bannerIdx = i),
          ),
          items: List.generate(displaySlides.length, (i) {
            final slide = displaySlides[i] as Map;
            // Mobile image preferred
            final imgUrl =
                (slide['image_mobile'] as String? ?? '').startsWith('http')
                    ? slide['image_mobile'] as String
                    : (slide['image'] as String? ?? '').startsWith('http')
                        ? slide['image'] as String
                        : '';
            final title = slide['title'] as String? ?? '';
            final label = slide['primaryLabel'] as String? ??
                slide['cta'] as String? ?? 'View';
            final route = slide['primaryHref'] as String? ??
                slide['route'] as String? ?? '/';

            return GestureDetector(
              onTap: () => context.go(route),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: double.infinity,
                    height: 200,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      // Fallback gradient if image fails
                      gradient: [FD.heroGrad, FD.buyGrad, FD.repairGrad,
                          FD.sellGrad][i % 4],
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // ── Full-bleed image ──────────────────────────
                        if (imgUrl.isNotEmpty)
                          Image.network(
                            imgUrl,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),

                        // ── Bottom dark gradient for text ─────────────
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          height: 100,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Colors.black.withOpacity(0.75),
                                  Colors.black.withOpacity(0.3),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.6, 1.0],
                              ),
                            ),
                          ),
                        ),

                        // ── Title + CTA — with safe bottom padding ────
                        Positioned(
                          bottom: 20,
                          left: 18,
                          right: 18,
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                    shadows: [
                                      Shadow(
                                          color: Colors.black54,
                                          blurRadius: 8),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: FD.primary,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: FD.primary.withOpacity(0.4),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        // Dot indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(displaySlides.length, (i) {
            final isActive = i == _bannerIdx;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isActive ? 20 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: isActive ? FD.primary : FD.border,
              ),
            );
          }),
        ),
      ],
    );
  }

  // ── Quick Actions ──────────────────────────────────────────────────────────

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      _QuickAction('Sell\nPhone',   Icons.sell_rounded,          FD.sellGrad,   '/sell',       'assets/images/sell.jpg'),
      _QuickAction('Buy\nPhone',    Icons.phone_android_rounded,  FD.buyGrad,    '/buy',        'assets/images/buy.jpg'),
      _QuickAction('Repair\nDevice',Icons.build_rounded,          FD.repairGrad, '/repair',     'assets/images/repair.png'),
      _QuickAction('Buy\nLaptop',   Icons.laptop_rounded,
          const LinearGradient(colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)]),
          '/buy-laptops',  'assets/images/laptop.png'),
      _QuickAction('Spare\nParts',  Icons.settings_suggest_rounded,
          const LinearGradient(colors: [Color(0xFF06B6D4), Color(0xFF10B981)]),
          '/spare-parts',  'assets/images/parts.png'),
      _QuickAction('Recycle\nPhone',Icons.recycling_rounded,
          const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF4F46E5)]),
          '/recycle'), // keep icon for recycle
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.05, // slightly taller to fit 2-line label
        children: actions.asMap().entries.map((e) {
          final a = e.value;
          return FadeSlideIn(
            delay: Duration(milliseconds: 60 * e.key),
            child: GestureDetector(
              onTap: () {
                // Buy Laptop → go to /buy on Laptops tab
                if (a.route == '/buy-laptops') {
                  ref.read(buyInitialTabProvider.notifier).state = 1;
                  context.go('/buy');
                } else {
                  context.go(a.route);
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: FD.background,
                  border: Border.all(color: FD.border),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: a.imagePath != null ? null : a.gradient,
                        color: a.imagePath != null ? Colors.transparent : null,
                        boxShadow: a.imagePath == null ? [
                          BoxShadow(
                            color: FD.primary.withOpacity(0.18),
                            blurRadius: 8,
                            spreadRadius: -2,
                          ),
                        ] : null,
                      ),
                      child: a.imagePath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                a.imagePath!,
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Icon(a.icon, color: Colors.white, size: 20),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        a.label,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: FD.heading,
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Stats ──────────────────────────────────────────────────────────────────

  Widget _buildStats() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _StatTile(
              label: 'Pincodes',
              value: '19K+',
              sub: 'PAN India',
              icon: Icons.location_on_rounded,
              gradient: FD.sellGrad,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatTile(
              label: 'Customers',
              value: '12.4K+',
              sub: '↑ Growing',
              icon: Icons.people_rounded,
              gradient: FD.buyGrad,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatTile(
              label: 'Rating',
              value: '4.9⭐',
              sub: 'Verified',
              icon: Icons.star_rounded,
              gradient: FD.repairGrad,
            ),
          ),
        ],
      ),
    );
  }

  // ── Featured Products ──────────────────────────────────────────────────────

  Widget _buildFeaturedProducts(List<Map<String, dynamic>> products) {
    return SizedBox(
      height: 230,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final p = products[i];
          return FadeSlideIn(
            delay: Duration(milliseconds: 50 * i),
            child: _DarkProductCard(
              product: p,
              onTap: () => context.push('/product/${p['id']}'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductsShimmer() {
    return SizedBox(
      height: 230,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) =>
            DarkShimmer(width: 150, height: 220, radius: 20),
      ),
    );
  }

  // ── Services ───────────────────────────────────────────────────────────────

  Widget _buildServices(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 28, 0, 0),
      child: Column(
        children: [
          SectionHeader(
            title: 'Our Services',
            subtitle: 'Everything for your device',
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _ServiceBanner(
                  title: 'Sell Your Old Phone',
                  subtitle: 'Free doorstep pickup · Instant cash/UPI',
                  icon: Icons.sell_rounded,
                  gradient: FD.sellGrad,
                  onTap: () => context.go('/sell'),
                  badge: 'Free Pickup',
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ServiceMiniCard(
                        title: 'Repair',
                        subtitle: '30 Min\nDoorstep',
                        icon: Icons.build_rounded,
                        gradient: FD.repairGrad,
                        onTap: () => context.go('/repair'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ServiceMiniCard(
                        title: 'Recycle',
                        subtitle: 'Eco · Data\nWiped',
                        icon: Icons.recycling_rounded,
                        gradient: FD.buyGrad,
                        onTap: () => context.go('/recycle'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Reviews ────────────────────────────────────────────────────────────────

  Widget _buildReviews(List<Map<String, dynamic>> reviews) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 28, 0, 0),
      child: Column(
        children: [
          SectionHeader(
            title: 'What Customers Say',
            subtitle: 'Verified reviews',
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 140,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: reviews.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (ctx, i) {
                final r = reviews[i];
                final rating = (r['rating'] as num?)?.toInt() ?? 5;
                return GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: SizedBox(
                    width: 200,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: List.generate(
                              5,
                              (j) => Icon(
                                    j < rating
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    size: 12,
                                    color:
                                        j < rating ? FD.orange : FD.textMuted,
                                  )),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Text(
                            r['comment'] as String? ?? '',
                            style: const TextStyle(
                                fontSize: 11,
                                color: FD.secondaryText,
                                height: 1.4),
                            overflow: TextOverflow.fade,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: FD.primaryGrad,
                              ),
                              child: Center(
                                child: Text(
                                  (r['reviewer_name'] as String? ?? 'U')[0]
                                      .toUpperCase(),
                                  style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                r['reviewer_name'] as String? ?? 'Customer',
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: FD.heading),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Helper Widgets ───────────────────────────────────────────────────────────

class _QuickAction {
  final String label;
  final IconData icon;
  final Gradient gradient;
  final String route;
  final String? imagePath; // local asset image, replaces icon when set
  _QuickAction(this.label, this.icon, this.gradient, this.route, [this.imagePath]);
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: FD.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: FD.border),
        ),
        child: Icon(icon, color: FD.secondaryText, size: 20),
      ),
    );
  }
}

class _DarkProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onTap;
  const _DarkProductCard({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final images = (product['images'] as List?)?.cast<String>() ?? [];
    final price = (product['price'] as num?)?.toInt() ?? 0;
    final originalPrice = (product['original_price'] as num?)?.toInt() ?? 0;
    final discount = (product['discount_percent'] as num?)?.toInt() ?? 0;
    final title = product['title'] as String? ?? '';
    final warranty = (product['warranty_months'] as num?)?.toInt() ?? 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 155,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: FD.background,
          border: Border.all(color: FD.border),
          boxShadow: FD.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  child: SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: FunduImage(
                      url: images.isNotEmpty ? images.first : null,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                if (discount > 0)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        gradient: FD.primaryGrad,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '-$discount%',
                        style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: FD.heading,
                        height: 1.3),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: (b) => FD.primaryGrad.createShader(
                            Rect.fromLTWH(0, 0, b.width, b.height)),
                        child: Text(
                          '₹${_fmt(price)}',
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Colors.white),
                        ),
                      ),
                      if (originalPrice > price) ...[
                        const SizedBox(width: 4),
                        Text(
                          '₹${_fmt(originalPrice)}',
                          style: const TextStyle(
                              fontSize: 9,
                              color: FD.secondaryText,
                              decoration: TextDecoration.lineThrough),
                        ),
                      ],
                    ],
                  ),
                  if (warranty > 0) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.verified_rounded,
                            size: 10, color: FD.green),
                        const SizedBox(width: 3),
                        Text('${warranty}M Warranty',
                            style: const TextStyle(
                                fontSize: 9,
                                color: FD.green,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(int n) {
    if (n >= 100000) return '${(n / 100000).toStringAsFixed(1)}L';
    if (n >= 1000) {
      final s = n.toString();
      return '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
    }
    return '$n';
  }
}

class _ServiceBanner extends StatelessWidget {
  final String title, subtitle, badge;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;

  const _ServiceBanner({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
    required this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: gradient,
          boxShadow: FD.glowViolet,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              right: -10,
              top: -10,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.07),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NeonBadge(label: badge, color: Colors.white),
                        const SizedBox(height: 3),
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700)),
                        Text(subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.75),
                                fontSize: 11)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      size: 14, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _ServiceMiniCard extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;

  const _ServiceMiniCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        // No fixed height — let content determine it
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: gradient,
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                  Text(subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.75),
                          fontSize: 10,
                          height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact stat tile — no overflow, all text clipped properly
class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final IconData icon;
  final Gradient gradient;

  const _StatTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: gradient,
        boxShadow: [
          BoxShadow(
            color: FD.primary.withOpacity(0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withOpacity(0.8),
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              sub,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rainbow logo matching the official Fundu logo colors
class _FunduLogo extends StatelessWidget {
  const _FunduLogo();

  @override
  Widget build(BuildContext context) {
    // Each letter matches the logo: F=pink, u=orange, n=green, d=blue, u=purple
    const letters = [
      _LetterData('F', Color(0xFFFF2D87)),
      _LetterData('u', Color(0xFFFF9500)),
      _LetterData('n', Color(0xFF34C759)),
      _LetterData('d', Color(0xFF007AFF)),
      _LetterData('u', Color(0xFF8B5CF6)),
    ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: letters
          .map((l) => Text(
                l.letter,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: l.color,
                  height: 1,
                ),
              ))
          .toList(),
    );
  }
}

class _LetterData {
  final String letter;
  final Color color;
  const _LetterData(this.letter, this.color);
}
