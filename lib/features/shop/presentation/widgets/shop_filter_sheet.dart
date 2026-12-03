import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class ShopFilterSheet extends StatefulWidget {
  final List<String> selectedBrands;
  final RangeValues priceRange;
  final double minRating;

  const ShopFilterSheet({
    super.key,
    required this.selectedBrands,
    required this.priceRange,
    required this.minRating,
  });

  @override
  State<ShopFilterSheet> createState() => _ShopFilterSheetState();
}

class _ShopFilterSheetState extends State<ShopFilterSheet> {
  late List<String> _tempBrands;
  late RangeValues _tempPriceRange;
  late double _tempMinRating;

  final List<String> _allBrands = [
    'Pedigree', 'Drools', 'Royal Canin', 'Farmina', 'Acana',
    'Orijen', 'KONG', 'Trixie', 'Petstages', 'Barkbutler',
    'HUFT', 'Pet Vogue', 'Beaphar', 'Himalaya', 'Generic'
  ];

  @override
  void initState() {
    super.initState();
    _tempBrands = List.from(widget.selectedBrands);
    _tempPriceRange = widget.priceRange;
    _tempMinRating = widget.minRating;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderGray,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filters',
                style: AppTheme.headingStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _tempBrands.clear();
                    _tempPriceRange = const RangeValues(0, 10000);
                    _tempMinRating = 0.0;
                  });
                },
                child: Text(
                  'Reset All',
                  style: AppTheme.bodyStyle(
                    fontSize: 12,
                    color: AppTheme.brandOrange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 12),

          // Brands Filter
          Text(
            'Brands',
            style: AppTheme.headingStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _allBrands.length,
              itemBuilder: (context, index) {
                final brand = _allBrands[index];
                final isSelected = _tempBrands.contains(brand);
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(brand),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _tempBrands.add(brand);
                        } else {
                          _tempBrands.remove(brand);
                        }
                      });
                    },
                    selectedColor: AppTheme.brandTeal.withValues(alpha: 0.15),
                    checkmarkColor: AppTheme.brandTeal,
                    labelStyle: AppTheme.bodyStyle(
                      fontSize: 11,
                      color: isSelected ? AppTheme.brandTeal : AppTheme.primaryCharcoal,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    backgroundColor: AppTheme.bgBase,
                    side: BorderSide(
                      color: isSelected ? AppTheme.brandTeal : AppTheme.borderGray,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // Price range
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Price Range (INR)',
                style: AppTheme.headingStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              Text(
                '₹${_tempPriceRange.start.toStringAsFixed(0)} - ₹${_tempPriceRange.end.toStringAsFixed(0)}',
                style: AppTheme.monoStyle(
                  fontSize: 12,
                  color: AppTheme.brandTeal,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          RangeSlider(
            values: _tempPriceRange,
            min: 0,
            max: 10000,
            divisions: 20,
            activeColor: AppTheme.brandTeal,
            inactiveColor: AppTheme.borderGray,
            labels: RangeLabels(
              '₹${_tempPriceRange.start.toStringAsFixed(0)}',
              '₹${_tempPriceRange.end.toStringAsFixed(0)}',
            ),
            onChanged: (values) {
              setState(() {
                _tempPriceRange = values;
              });
            },
          ),
          const SizedBox(height: 16),

          // Rating
          Text(
            'Minimum Rating',
            style: AppTheme.headingStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [0.0, 3.0, 4.0, 4.5].map((rating) {
              final isSelected = _tempMinRating == rating;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: ChoiceChip(
                    label: Text(
                      rating == 0.0 ? 'All' : '$rating ★+',
                      textAlign: TextAlign.center,
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _tempMinRating = rating;
                        });
                      }
                    },
                    selectedColor: AppTheme.primaryCharcoal,
                    labelStyle: AppTheme.bodyStyle(
                      fontSize: 11,
                      color: isSelected ? Colors.white : AppTheme.primaryCharcoal,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppTheme.borderGray),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppTheme.borderGray),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    'Cancel',
                    style: AppTheme.bodyStyle(fontSize: 13, color: AppTheme.primaryCharcoal),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context, {
                      'brands': _tempBrands,
                      'priceRange': _tempPriceRange,
                      'minRating': _tempMinRating,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryCharcoal,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    'Apply Filters',
                    style: AppTheme.bodyStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
