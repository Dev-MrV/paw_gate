import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/widgets/app_back_scope.dart';
import 'widgets/product_card.dart';
import 'widgets/product_photo.dart';
import 'widgets/shop_filter_sheet.dart';
import 'wishlist_screen.dart';

class GroomingShopView extends StatefulWidget {
  const GroomingShopView({super.key});

  @override
  State<GroomingShopView> createState() => _GroomingShopViewState();
}

class _GroomingShopViewState extends State<GroomingShopView> {
  String _searchQuery = '';
  String _activeCategory = 'All';
  bool _showOrdersTab = false;
  AppBackScope? _backScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _backScope = AppBackScope.maybeOf(context);
    _backScope?.onRegister(0, _handleBackPressed);
  }

  @override
  void dispose() {
    _backScope?.onUnregister(0);
    super.dispose();
  }

  bool _handleBackPressed() {
    if (_showOrdersTab) {
      setState(() => _showOrdersTab = false);
      return true;
    }
    return false;
  }

  // Filter attributes
  List<String> _selectedBrands = [];
  RangeValues _priceRange = const RangeValues(0, 10000);
  double _minRating = 0.0;

  final List<String> _categories = [
    'All',
    'Dog Food',
    'Puppy Food',
    'Treats',
    'Dog Toys',
    'Dog Beds',
    'Bowls',
    'Grooming',
    'Health Care',
    'Supplements',
    'Leashes',
    'Collars',
    'Harnesses',
    'Carriers',
    'Training',
  ];

  int get _activeFilterCount {
    int count = 0;
    if (_selectedBrands.isNotEmpty) count++;
    if (_priceRange.start > 0 || _priceRange.end < 10000) count++;
    if (_minRating > 0.0) count++;
    return count;
  }

  void _clearFilters() {
    setState(() {
      _selectedBrands.clear();
      _priceRange = const RangeValues(0, 10000);
      _minRating = 0.0;
    });
  }

  Future<void> _openFilters(BuildContext context) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ShopFilterSheet(
        selectedBrands: _selectedBrands,
        priceRange: _priceRange,
        minRating: _minRating,
      ),
    );

    if (result != null) {
      setState(() {
        _selectedBrands = result['brands'] as List<String>;
        _priceRange = result['priceRange'] as RangeValues;
        _minRating = result['minRating'] as double;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgBase,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _showOrdersTab
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppTheme.primaryCharcoal),
                tooltip: 'Back to Shop',
                onPressed: () => setState(() => _showOrdersTab = false),
              )
            : null,
        title: Text(
          _showOrdersTab ? 'Orders History' : 'PawMart Pet Shop',
          style: AppTheme.headingStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [
          // Wishlist Icon with count badge
          Consumer<AppProvider>(
            builder: (context, provider, child) {
              final wishlistCount = provider.wishlist.length;
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.favorite_border, color: AppTheme.primaryCharcoal),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const WishlistScreen()),
                      );
                    },
                    tooltip: 'Wishlist',
                  ),
                  if (wishlistCount > 0)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 14,
                          minHeight: 14,
                        ),
                        child: Text(
                          '$wishlistCount',
                          style: AppTheme.monoStyle(
                            fontSize: 7,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          // Order History Toggle
          IconButton(
            icon: Icon(
              _showOrdersTab ? Icons.storefront_outlined : Icons.receipt_long_outlined,
              color: AppTheme.primaryCharcoal,
            ),
            onPressed: () {
              setState(() {
                _showOrdersTab = !_showOrdersTab;
              });
            },
            tooltip: _showOrdersTab ? 'Show Shop' : 'Show Orders',
          ),
          // Cart Button
          Consumer<AppProvider>(
            builder: (context, provider, child) {
              final count = provider.cart.fold(0, (sum, item) => sum + item.quantity);
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_bag_outlined, color: AppTheme.primaryCharcoal),
                    onPressed: () => _openCartDrawer(context),
                  ),
                  if (count > 0)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppTheme.brandOrange,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '$count',
                          style: AppTheme.monoStyle(
                            fontSize: 8,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: AppTheme.borderGray, height: 1.0),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _showOrdersTab ? const _OrdersPipelineSection() : _buildCatalogSection(),
      ),
    );
  }

  Widget _buildCatalogSection() {
    return Column(
      key: const ValueKey('catalog'),
      children: [
        // Search & Filters Header
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              // Search Bar & Filter Button Row
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      style: AppTheme.bodyStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search products',
                        hintStyle: AppTheme.bodyStyle(color: Colors.grey.shade400, fontSize: 13),
                        prefixIcon: const Icon(Icons.search, size: 18, color: Colors.grey),
                        filled: true,
                        fillColor: AppTheme.bgBase,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Filter button
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.bgBase,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.all(12),
                        ),
                        icon: const Icon(Icons.tune, color: AppTheme.primaryCharcoal, size: 20),
                        onPressed: () => _openFilters(context),
                      ),
                      if (_activeFilterCount > 0)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppTheme.brandTeal,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                        ),
                            child: Text(
                              '$_activeFilterCount',
                              style: AppTheme.monoStyle(
                                fontSize: 8,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Category Pills
              SizedBox(
                height: 38,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final active = _activeCategory == cat;
                    return GestureDetector(
                      onTap: () => setState(() => _activeCategory = cat),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8.0),
                        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
                        decoration: BoxDecoration(
                          color: active ? AppTheme.primaryCharcoal : AppTheme.bgBase,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: active ? AppTheme.primaryCharcoal : AppTheme.borderGray,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            cat,
                            style: AppTheme.bodyStyle(
                              fontSize: 11,
                              color: active ? Colors.white : Colors.grey.shade700,
                              fontWeight: active ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Active filters row (if any exist)
              if (_activeFilterCount > 0) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 30,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      // Brands filter chip
                      if (_selectedBrands.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(right: 6.0),
                          child: Chip(
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppTheme.borderGray),
                            label: Text(
                              'Brands (${_selectedBrands.length})',
                              style: AppTheme.bodyStyle(fontSize: 10, color: AppTheme.brandTeal),
                            ),
                            deleteIcon: const Icon(Icons.close, size: 10, color: Colors.grey),
                            onDeleted: () {
                              setState(() {
                                _selectedBrands.clear();
                              });
                            },
                          ),
                        ),
                      // Price range chip
                      if (_priceRange.start > 0 || _priceRange.end < 10000)
                        Padding(
                          padding: const EdgeInsets.only(right: 6.0),
                          child: Chip(
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppTheme.borderGray),
                            label: Text(
                              '₹${_priceRange.start.toStringAsFixed(0)}-₹${_priceRange.end.toStringAsFixed(0)}',
                              style: AppTheme.bodyStyle(fontSize: 10, color: AppTheme.brandTeal),
                            ),
                            deleteIcon: const Icon(Icons.close, size: 10, color: Colors.grey),
                            onDeleted: () {
                              setState(() {
                                _priceRange = const RangeValues(0, 10000);
                              });
                            },
                          ),
                        ),
                      // Rating filter chip
                      if (_minRating > 0.0)
                        Padding(
                          padding: const EdgeInsets.only(right: 6.0),
                          child: Chip(
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppTheme.borderGray),
                            label: Text(
                              '$_minRating★+',
                              style: AppTheme.bodyStyle(fontSize: 10, color: AppTheme.brandTeal),
                            ),
                            deleteIcon: const Icon(Icons.close, size: 10, color: Colors.grey),
                            onDeleted: () {
                              setState(() {
                                _minRating = 0.0;
                              });
                            },
                          ),
                        ),
                      // Clear button
                      TextButton(
                        onPressed: _clearFilters,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Clear All',
                          style: AppTheme.bodyStyle(fontSize: 10, color: AppTheme.brandOrange, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(color: AppTheme.borderGray, height: 1.0),
        // Product Grid
        Expanded(
          child: Consumer<AppProvider>(
            builder: (context, provider, child) {
              final filtered = provider.products.where((p) {
                // Category match
                final matchCat = _activeCategory == 'All' || p.category == _activeCategory;

                // Brand match
                final matchBrand = _selectedBrands.isEmpty || _selectedBrands.contains(p.brand);

                // Price match
                final price = p.discountedPrice;
                final matchPrice = price >= _priceRange.start && price <= _priceRange.end;

                // Rating match
                final matchRating = p.rating >= _minRating;

                // Query match
                final query = _searchQuery.toLowerCase();
                final matchQuery = query.isEmpty ||
                    p.name.toLowerCase().contains(query) ||
                    p.brand.toLowerCase().contains(query) ||
                    p.description.toLowerCase().contains(query);

                return matchCat && matchBrand && matchPrice && matchRating && matchQuery;
              }).toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off_outlined, size: 48, color: Colors.grey.shade300),
                      const SizedBox(height: 8),
                      Text('No items match search criteria.', style: AppTheme.headingStyle(fontSize: 14)),
                      Text('Try adjusting your filters.', style: AppTheme.bodyStyle(fontSize: 11)),
                    ],
                  ),
                );
              }

              return GridView.builder(
                padding: const EdgeInsets.all(16),
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 230,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 278,
                ),
                itemCount: filtered.length,
                itemBuilder: (context, idx) {
                  final product = filtered[idx];
                  return ProductCard(product: product);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // Open multi-step cart drawer
  void _openCartDrawer(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return const _CartCheckoutModal();
      },
    );
  }
}

// Multi-step Checkout bottom sheet
class _CartCheckoutModal extends StatefulWidget {
  const _CartCheckoutModal();

  @override
  State<_CartCheckoutModal> createState() => _CartCheckoutModalState();
}

class _CartCheckoutModalState extends State<_CartCheckoutModal> {
  int _step = 1; // 1: Cart list review, 2: Payment forms, 3: Success Invoice
  bool _isProcessing = false;

  // Payment Form Controllers
  final _addressController = TextEditingController(text: '425 Mission St, San Francisco, CA');
  final _cardholderController = TextEditingController(text: 'Cooper Owner');
  final _cardNumberController = TextEditingController(text: '4111 2222 3333 4444');
  final _expiryController = TextEditingController(text: '08/29');
  final _cvvController = TextEditingController(text: '321');

  @override
  Widget build(BuildContext context) {
    // Height changes based on keyboards and steps
    final viewInsets = MediaQuery.of(context).viewInsets;
    return Container(
      height: MediaQuery.of(context).size.height * 0.82 + viewInsets.bottom,
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: 16 + viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle Indicator
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Step title header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _step == 1
                    ? '🛒 Review Basket'
                    : _step == 2
                        ? '💳 Checkout Details'
                        : '🎉 Order Completed',
                style: AppTheme.headingStyle(fontSize: 16),
              ),
              if (_step != 3)
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
            ],
          ),
          const Divider(height: 16),
          // Active checkout screen switcher
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _step == 1
                  ? _buildStep1CartList(context)
                  : _step == 2
                      ? _buildStep2Payment()
                      : _buildStep3Success(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1CartList(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        if (provider.cart.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey.shade200),
                const SizedBox(height: 8),
                Text('Your shopping cart is empty.', style: AppTheme.headingStyle(fontSize: 14)),
                const SizedBox(height: 16),
                SizedBox(
                  width: 150,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryCharcoal),
                    child: const Text('Go Browsing', style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
              ],
            ),
          );
        }

        final subtotal = provider.cart.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));

        return Column(
          key: const ValueKey('step1'),
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: provider.cart.length,
                physics: const BouncingScrollPhysics(),
                itemBuilder: (context, idx) {
                  final item = provider.cart[idx];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8.0),
                    padding: const EdgeInsets.all(8.0),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.borderGray),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ProductPhoto(
                            product: item.product,
                            width: 48,
                            height: 48,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.headingStyle(fontSize: 12)),
                              Text('₹${item.product.price}', style: AppTheme.monoStyle(fontSize: 10, color: Colors.grey)),
                            ],
                          ),
                        ),
                        // Increment/Decrement controls
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline, size: 18),
                              onPressed: () => provider.updateCartQuantity(item.product.id, item.quantity - 1),
                            ),
                            Text('${item.quantity}', style: AppTheme.monoStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline, size: 18),
                              onPressed: () => provider.updateCartQuantity(item.product.id, item.quantity + 1),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Basket Subtotal:', style: AppTheme.bodyStyle(fontSize: 12)),
                  Text(
                    '₹${subtotal.toStringAsFixed(2)}',
                    style: AppTheme.monoStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryCharcoal,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => setState(() => _step = 2),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Proceed to Payment', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward, color: Colors.white, size: 16),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStep2Payment() {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        final total = provider.cart.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));

        return SingleChildScrollView(
          key: const ValueKey('step2'),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Card Mockup Container
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryCharcoal, Color(0xFF1E293B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('PAWS GATE SECURE PAY', style: AppTheme.monoStyle(fontSize: 9, color: Colors.white70, fontWeight: FontWeight.bold)),
                        const Icon(Icons.pets, color: Colors.white, size: 18),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _cardNumberController.text.isEmpty ? '•••• •••• •••• ••••' : _cardNumberController.text,
                      style: AppTheme.monoStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('CARDHOLDER', style: AppTheme.monoStyle(fontSize: 7, color: Colors.white54)),
                            Text(_cardholderController.text.toUpperCase(), style: AppTheme.bodyStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('EXPIRES', style: AppTheme.monoStyle(fontSize: 7, color: Colors.white54)),
                            Text(_expiryController.text, style: AppTheme.monoStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Fields
              TextField(
                controller: _cardholderController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Cardholder Name', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                style: AppTheme.bodyStyle(fontSize: 12),
              ),
              TextField(
                controller: _cardNumberController,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Card Number', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                style: AppTheme.bodyStyle(fontSize: 12),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _expiryController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Expiry Date', hintText: 'MM/YY', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                      style: AppTheme.bodyStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _cvvController,
                      onChanged: (_) => setState(() {}),
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'CVV', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                      style: AppTheme.bodyStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Delivery Street Address', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                style: AppTheme.bodyStyle(fontSize: 12),
              ),
              const SizedBox(height: 16),
              // Authorization Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.brandTeal,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isProcessing
                    ? null
                    : () async {
                        if (_addressController.text.trim().isEmpty || _cardholderController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please complete checkout address and details.')),
                          );
                          return;
                        }

                        setState(() => _isProcessing = true);
                        await Future.delayed(const Duration(milliseconds: 1500));
                        
                        // Submit Order to Provider
                        provider.placeOrder(
                          cardBrand: _cardNumberController.text.startsWith('4') ? 'Visa' : 'Mastercard',
                          last4: _cardNumberController.text.length >= 4
                              ? _cardNumberController.text.substring(_cardNumberController.text.length - 4)
                              : '4444',
                          address: _addressController.text,
                        );

                        if (mounted) {
                          setState(() {
                            _isProcessing = false;
                            _step = 3;
                          });
                        }
                      },
                child: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.0),
                      )
                    : Text(
                        'Authorize & Pay ₹${total.toStringAsFixed(2)}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(height: 6),
              OutlinedButton(
                onPressed: () => setState(() => _step = 1),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: AppTheme.borderGray),
                ),
                child: const Text('Back to basket', style: TextStyle(color: AppTheme.primaryCharcoal)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStep3Success() {
    return Column(
      key: const ValueKey('step3'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.check_circle_outline, size: 72, color: AppTheme.brandTeal),
        const SizedBox(height: 10),
        Text(
          'Receipt Finalized!',
          style: AppTheme.headingStyle(fontSize: 16, color: AppTheme.brandTeal),
        ),
        const SizedBox(height: 6),
        Text(
          'Your card was successfully billed. The package will be shipped within 2-3 hours.',
          textAlign: TextAlign.center,
          style: AppTheme.bodyStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.bgPeach,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Delivery ETA: 2 Working Days (Express)',
            style: AppTheme.monoStyle(fontSize: 10, color: AppTheme.brandOrange, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryCharcoal,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Acknowledge & Exit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}

// Order History & Dispatch Tracker Section
class _OrdersPipelineSection extends StatelessWidget {
  const _OrdersPipelineSection();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      key: const ValueKey('orders'),
      builder: (context, provider, child) {
        if (provider.orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.assignment_outlined, size: 48, color: Colors.grey.shade300),
                const SizedBox(height: 8),
                Text('No order history found.', style: AppTheme.headingStyle(fontSize: 14)),
                Text('Check back after placing purchases.', style: AppTheme.bodyStyle(fontSize: 11)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          physics: const BouncingScrollPhysics(),
          itemCount: provider.orders.length,
          itemBuilder: (context, idx) {
            final order = provider.orders[idx];
            return Card(
              margin: const EdgeInsets.only(bottom: 12.0),
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: AppTheme.borderGray),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Order Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Order #${order.id}',
                          style: AppTheme.headingStyle(fontSize: 13),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: order.status == 'delivered' ? Colors.green.shade50 : Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            order.status.toUpperCase(),
                            style: AppTheme.monoStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: order.status == 'delivered' ? Colors.green.shade700 : Colors.amber.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Address: ${order.deliveryAddress}',
                      style: AppTheme.bodyStyle(fontSize: 10, color: Colors.grey.shade400),
                    ),
                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 10),
                    // Items list preview
                    Column(
                      children: order.items.map((item) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.product.name} (x${item.quantity})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.bodyStyle(fontSize: 11),
                                ),
                              ),
                              Text(
                                '₹${(item.product.price * item.quantity).toStringAsFixed(2)}',
                                style: AppTheme.monoStyle(fontSize: 10),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 10),
                    // Total Summary
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Paid total:', style: AppTheme.bodyStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        Text(
                          '₹${order.totalAmount.toStringAsFixed(2)}',
                          style: AppTheme.monoStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Delivery Step Progress Indicator
                    _buildTrackingTimeline(context, order.trackingStep),
                    if (order.status != 'delivered') ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => provider.cancelOrder(order.id),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          side: BorderSide(color: Colors.red.shade200),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          'Cancel Order & Refund',
                          style: AppTheme.bodyStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTrackingTimeline(BuildContext context, int step) {
    // step ranges from 0 to 3: Processing, Confirmed, Shipping, Delivered
    final stages = ['Processed', 'Confirmed', 'Dispatched', 'Delivered'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: List.generate(stages.length, (idx) {
            final active = idx <= step;
            return Expanded(
              child: Row(
                children: [
                  // Dot
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: active ? AppTheme.brandTeal : AppTheme.borderGray,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: active ? Colors.teal.shade700 : AppTheme.borderGray,
                        width: 1,
                      ),
                    ),
                  ),
                  // Line
                  if (idx < stages.length - 1)
                    Expanded(
                      child: Container(
                        height: 2,
                        color: idx < step ? AppTheme.brandTeal : AppTheme.borderGray,
                      ),
                    ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        // Labels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(stages.length, (idx) {
            final active = idx <= step;
            return Text(
              stages[idx],
              style: AppTheme.monoStyle(
                fontSize: 8,
                color: active ? AppTheme.brandTeal : Colors.grey.shade400,
                fontWeight: active ? FontWeight.bold : FontWeight.normal,
              ),
            );
          }),
        ),
      ],
    );
  }
}
