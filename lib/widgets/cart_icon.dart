import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Ikon keranjang dengan badge angka jumlah item.
class CartIcon extends StatelessWidget {
  final int itemCount;
  final VoidCallback onTap;

  const CartIcon({super.key, required this.itemCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        IconButton(
          onPressed: onTap,
          tooltip: 'Keranjang',
          icon: const Icon(
            Icons.shopping_bag_outlined,
            color: AppColors.mocha,
            size: 26,
          ),
        ),
        if (itemCount > 0)
          Positioned(
            right: 4,
            top: 4,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: AppColors.roseDark,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: AppColors.cream, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  itemCount > 99 ? '99+' : '$itemCount',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
