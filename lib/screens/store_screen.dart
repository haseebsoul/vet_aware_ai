import 'package:material_ui/material_ui.dart';

import '../data/demo_catalog.dart';
import '../services/catalog_repository.dart';
import '../services/local_store.dart';
import 'cart_screen.dart';
import '../design_system/motion.dart';

/// Store catalog (Firestore `products` when seeded, otherwise the
/// bundled catalog): search, category pills, species filter, sort,
/// wishlist, add-to-cart. Availability is confirmed at checkout;
/// orders persist (see cart_screen.dart).
class StoreScreen extends StatefulWidget {
  /// Preselected category pill (e.g. Health → Grooming opens the
  /// store already filtered to grooming products).
  final String? initialCategory;
  const StoreScreen({super.key, this.initialCategory});
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

enum _Sort { featured, priceLow, priceHigh, rating }

class _StoreScreenState extends State<StoreScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  int _visible = 12;
  late String _category = widget.initialCategory ?? 'All';
  String _species = 'All';
  String _query = '';
  _Sort _sort = _Sort.featured;
  bool _wishlistOnly = false;
  List<DemoProduct> _catalog = demoStoreProducts;

  @override
  void initState() {
    super.initState();
    LocalStore.ensureLoaded();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 500 &&
          _visible < _filtered.length) {
        setState(() => _visible += 12);
      }
    });
    CatalogRepository.loadProducts().then((v) {
      for (final product in v) {
        LocalStore.productOverrides[product.id] = product;
      }
      if (mounted) setState(() => _catalog = v);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<DemoProduct> get _filtered {
    final q = _query.trim().toLowerCase();
    final list = _catalog.where((p) {
      if (_category != 'All' && p.category != _category) return false;
      if (_species != 'All' &&
          p.species != _species &&
          p.species != 'All pets') {
        return false;
      }
      if (_wishlistOnly && !LocalStore.wishlist.contains(p.id)) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          p.species.toLowerCase().contains(q);
    }).toList();
    switch (_sort) {
      case _Sort.featured:
        break;
      case _Sort.priceLow:
        list.sort((a, b) => a.pricePkr.compareTo(b.pricePkr));
      case _Sort.priceHigh:
        list.sort((a, b) => b.pricePkr.compareTo(a.pricePkr));
      case _Sort.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: Color(0xFFF4F3F0),
        title: const Text('Store'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Order history',
            icon: const Icon(Icons.receipt_long_rounded),
            onPressed: () => Navigator.of(context).push(
              VetPageRoute<void>(builder: (_) => const OrderHistoryScreen()),
            ),
          ),
          ValueListenableBuilder<int>(
            valueListenable: LocalStore.version,
            builder: (context, _, _) => IconButton(
              tooltip: 'Cart',
              icon: AnimatedBadge(
                count: LocalStore.cartCount,
                backgroundColor: Color(0xFF171717),
                child: const Icon(Icons.shopping_cart_rounded),
              ),
              onPressed: () => Navigator.of(context)
                  .push(VetPageRoute<void>(builder: (_) => const CartScreen())),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: LocalStore.version,
          builder: (context, _, _) {
            final products = _filtered;
            return SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Pet store',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF282828),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Food, toys, grooming and care essentials.',
                    style: TextStyle(color: Color(0xFF76716C)),
                  ),
                  const SizedBox(height: 14),
                  const StatusBanner(
                    text:
                        'Product catalog. Availability and delivery '
                        'are confirmed when you place your order; '
                        'payment is cash on delivery.',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search products…',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () => setState(() {
                                _search.clear();
                                _query = '';
                              }),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(color: Color(0xFFE2DED8)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(color: Color(0xFFE2DED8)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final c in demoProductCategories)
                          FilterPill(
                            label: c,
                            selected: _category == c,
                            onTap: () => setState(() {
                              _category = c;
                              _visible = 12;
                            }),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _CategoryImageStrip(category: _category, products: _catalog),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final s in demoSpecies)
                                FilterPill(
                                  label: s,
                                  selected: _species == s,
                                  onTap: () => setState(() => _species = s),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      FilterChip(
                        label: const Text('Wishlist'),
                        avatar: Icon(
                          _wishlistOnly
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 16,
                          color: _wishlistOnly
                              ? Colors.white
                              : Color(0xFF171717),
                        ),
                        selected: _wishlistOnly,
                        selectedColor: Color(0xFF171717),
                        backgroundColor: Color(0xFFEDE9E3),
                        labelStyle: TextStyle(
                          color: _wishlistOnly
                              ? Colors.white
                              : Color(0xFF282828),
                          fontWeight: FontWeight.w700,
                        ),
                        showCheckmark: false,
                        onSelected: (v) => setState(() => _wishlistOnly = v),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: PopupMenuButton<_Sort>(
                          tooltip: 'Sort products',
                          color: Colors.white,
                          elevation: 8,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          offset: const Offset(0, 48),
                          onSelected: (v) => setState(() {
                            _sort = v;
                            _visible = 12;
                          }),
                          itemBuilder: (context) => [
                            for (final (value, label, icon) in const [
                              (
                                _Sort.featured,
                                'Featured',
                                Icons.auto_awesome_rounded,
                              ),
                              (
                                _Sort.priceLow,
                                'Price: low to high',
                                Icons.arrow_upward_rounded,
                              ),
                              (
                                _Sort.priceHigh,
                                'Price: high to low',
                                Icons.arrow_downward_rounded,
                              ),
                              (_Sort.rating, 'Top rated', Icons.star_rounded),
                            ])
                              PopupMenuItem<_Sort>(
                                value: value,
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: _sort == value
                                            ? const Color(0xFF171717)
                                            : const Color(0xFFC8DFDC),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        icon,
                                        size: 16,
                                        color: _sort == value
                                            ? Colors.white
                                            : const Color(0xFF171717),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        label,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (_sort == value)
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        color: Color(0xFF713C4D),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFFE2DED8),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.sort_rounded, size: 18),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    switch (_sort) {
                                      _Sort.featured => 'Featured',
                                      _Sort.priceLow => 'Price: low to high',
                                      _Sort.priceHigh => 'Price: high to low',
                                      _Sort.rating => 'Top rated',
                                    },
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.keyboard_arrow_down_rounded),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      AnimatedCounter(
                        value: products.length,
                        style: const TextStyle(
                          color: Color(0xFF76716C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Text(
                        ' products in catalog',
                        style: TextStyle(
                          color: Color(0xFF76716C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (products.isEmpty)
                    EmptyState(
                      icon: Icons.storefront_rounded,
                      title: _wishlistOnly
                          ? 'Wishlist is empty'
                          : 'No products match',
                      message: _wishlistOnly
                          ? 'Tap the heart on a product to save it here.'
                          : 'Try a different search, category or species.',
                      actionLabel: 'Clear filters',
                      onAction: () => setState(() {
                        _category = 'All';
                        _species = 'All';
                        _query = '';
                        _search.clear();
                        _wishlistOnly = false;
                      }),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, c) {
                        final cols = c.maxWidth >= 900
                            ? 4
                            : c.maxWidth >= 600
                            ? 3
                            : 2;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                                mainAxisExtent: 330,
                              ),
                          itemCount: products.take(_visible).length,
                          itemBuilder: (context, i) => ScrollReveal(
                            index: i,
                            child: ProductCard(product: products[i]),
                          ),
                        );
                      },
                    ),
                  if (products.length > _visible) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _visible += 12),
                      icon: const Icon(Icons.expand_more_rounded),
                      label: Text(
                        'Load more (${products.length - _visible} remaining)',
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Many bundled images for the selected store category, horizontally
/// scrollable; tapping a tile opens that product.
class _CategoryImageStrip extends StatelessWidget {
  final String category;
  final List<DemoProduct> products;
  const _CategoryImageStrip({required this.category, required this.products});

  @override
  Widget build(BuildContext context) {
    final inCategory = category == 'All'
        ? products
        : products.where((p) => p.category == category).toList();
    // Product tiles plus category pet photos so every category shows
    // plenty of imagery even with few catalog rows.
    final petImages = demoAdoptionPets.map((p) => p.imagePath).toList();
    final tiles = <(String, String, DemoProduct?)>[
      for (final p in inCategory) (p.imagePath, p.name, p),
      for (var i = 0; i < petImages.length; i++)
        (petImages[i], '$category gallery', null),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          category == 'All' ? 'Browse photos' : '$category photos',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tiles.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final tile = tiles[i];
              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: tile.$3 == null
                    ? null
                    : () => Navigator.of(context).push(
                        VetPageRoute<void>(
                          builder: (_) =>
                              ProductDetailScreen(product: tile.$3!),
                        ),
                      ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    children: [
                      Image.asset(
                        tile.$1,
                        width: 150,
                        height: 120,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: 8,
                        child: Text(
                          tile.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            shadows: [Shadow(blurRadius: 6)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ProductCard extends StatelessWidget {
  final DemoProduct product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final wished = LocalStore.wishlist.contains(product.id);
    return PressScale(
      child: Card(
        margin: EdgeInsets.zero,
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFE2DED8)),
        ),
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            VetPageRoute<void>(
              builder: (_) => ProductDetailScreen(product: product),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    VetHero(
                      tag: VetHero.productTag(product.id),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.asset(
                          product.imagePath,
                          width: double.infinity,
                          height: 118,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            height: 118,
                            color: Color(0xFFDCD1ED),
                            child: const Icon(
                              Icons.shopping_bag_rounded,
                              size: 40,
                              color: Color(0xFF171717),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: wished
                              ? 'Remove from wishlist'
                              : 'Add to wishlist',
                          icon: Icon(
                            wished
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: Color(0xFF171717),
                            size: 20,
                          ),
                          onPressed: () =>
                              LocalStore.toggleWishlist(product.id),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (product.fromFirestore && product.reviews > 0) ...[
                      const Icon(
                        Icons.star_rounded,
                        size: 15,
                        color: Color(0xFFD9A441),
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          '${product.rating.toStringAsFixed(1)} '
                          '(${product.reviews})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF76716C),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        product.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF76716C),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF282828),
                  ),
                ),
                Text(
                  'For ${product.species}',
                  style: const TextStyle(
                    color: Color(0xFF76716C),
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (product.fromFirestore &&
                              product.compareAtPkr != null)
                            Text(
                              formatPkr(product.compareAtPkr!),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF76716C),
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          Text(
                            formatPkr(product.pricePkr),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF282828),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PressScale(
                      enabled: !product.fromFirestore || product.inStock,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Color(0xFF171717),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: (!product.fromFirestore || product.inStock)
                            ? () async {
                                await LocalStore.addToCart(product.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Added to cart: ${product.name}',
                                      ),
                                      action: SnackBarAction(
                                        label: 'View cart',
                                        onPressed: () => Navigator.of(context)
                                            .push(
                                              VetPageRoute<void>(
                                                builder: (_) =>
                                                    const CartScreen(),
                                              ),
                                            ),
                                      ),
                                    ),
                                  );
                                }
                              }
                            : null,
                        child: Text(
                          (!product.fromFirestore || product.inStock)
                              ? 'Add'
                              : 'Sold out',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Product detail with quantity picker, wishlist and add-to-cart / buy-now.
class ProductDetailScreen extends StatefulWidget {
  final DemoProduct product;
  const ProductDetailScreen({super.key, required this.product});
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _qty = 1;
  DemoProduct get p => widget.product;

  @override
  void initState() {
    super.initState();
    LocalStore.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: Color(0xFFF4F3F0),
        title: const Text('Product'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          ValueListenableBuilder<int>(
            valueListenable: LocalStore.version,
            builder: (context, _, _) => IconButton(
              tooltip: 'Cart',
              icon: AnimatedBadge(
                count: LocalStore.cartCount,
                backgroundColor: Color(0xFF171717),
                child: const Icon(Icons.shopping_cart_rounded),
              ),
              onPressed: () => Navigator.of(context)
                  .push(VetPageRoute<void>(builder: (_) => const CartScreen())),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: LocalStore.version,
          builder: (context, _, _) {
            final wished = LocalStore.wishlist.contains(p.id);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      VetHero(
                        tag: VetHero.productTag(p.id),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset(
                            p.imagePath,
                            width: double.infinity,
                            height: 300,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              height: 300,
                              color: Color(0xFFDCD1ED),
                              child: const Icon(
                                Icons.shopping_bag_rounded,
                                size: 72,
                                color: Color(0xFF171717),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF282828),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (p.fromFirestore && p.reviews > 0)
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 18,
                          color: Color(0xFFD9A441),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${p.rating.toStringAsFixed(1)} · ${p.reviews} reviews',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF76716C),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text(p.category)),
                      Chip(label: Text('For ${p.species}')),
                      Chip(
                        avatar: Icon(
                          (!p.fromFirestore || p.inStock)
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 16,
                          color: (!p.fromFirestore || p.inStock)
                              ? Color(0xFF2F6B5E)
                              : Color(0xFF8A6D1F),
                        ),
                        label: Text(
                          !p.fromFirestore
                              ? 'Availability confirmed at checkout'
                              : p.inStock
                              ? 'In stock (${p.stock})'
                              : 'Out of stock',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatPkr(p.pricePkr),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF282828),
                        ),
                      ),
                      if (p.fromFirestore && p.compareAtPkr != null) ...[
                        const SizedBox(width: 10),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            formatPkr(p.compareAtPkr!),
                            style: const TextStyle(
                              color: Color(0xFF76716C),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(p.description, style: const TextStyle(height: 1.45)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Text(
                        'Quantity',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        tooltip: 'Decrease quantity',
                        onPressed: _qty > 1
                            ? () => setState(() => _qty--)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          '$_qty',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Increase quantity',
                        onPressed:
                            (!p.fromFirestore ||
                                    (p.inStock && _qty < p.stock)) &&
                                _qty < 99
                            ? () => setState(() => _qty++)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => LocalStore.toggleWishlist(p.id),
                        icon: Icon(
                          wished
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: Color(0xFF171717),
                        ),
                        label: Text(wished ? 'Wishlisted' : 'Wishlist'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PressScale(
                          enabled: !p.fromFirestore || p.inStock,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Color(0xFF171717),
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                            onPressed: (!p.fromFirestore || p.inStock)
                                ? () async {
                                    await LocalStore.addToCart(p.id, qty: _qty);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Added $_qty × ${p.name} to cart.',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                : null,
                            icon: const Icon(Icons.add_shopping_cart_rounded),
                            label: Text(
                              (!p.fromFirestore || p.inStock)
                                  ? 'Add to cart'
                                  : 'Out of stock',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: (!p.fromFirestore || p.inStock)
                        ? () async {
                            await LocalStore.addToCart(p.id, qty: _qty);
                            if (context.mounted) {
                              await Navigator.of(context).push(
                                VetPageRoute<void>(
                                  builder: (_) => const CartScreen(),
                                ),
                              );
                            }
                          }
                        : null,
                    child: const Text('Buy now'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
