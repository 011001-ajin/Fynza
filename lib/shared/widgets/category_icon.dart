import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/category_palette.dart';
import '../models/appearance_preferences.dart';
import '../providers/theme_provider.dart';

class CategoryIcon extends ConsumerWidget {
  static const String customIconPrefix = 'custom:';

  final String iconKey;
  final int colorValue;
  final double size;
  final CategoryIconShape? shape;

  const CategoryIcon({
    super.key,
    required this.iconKey,
    required this.colorValue,
    this.size = 40,
    this.shape,
  });

  static IconData getIconData(String key) {
    switch (key) {
      case 'restaurant':
        return Icons.restaurant;
      case 'shopping_cart':
        return Icons.shopping_cart;
      case 'directions_car':
        return Icons.directions_car;
      case 'movie':
        return Icons.movie;
      case 'receipt_long':
        return Icons.receipt_long;
      case 'shopping_bag':
        return Icons.shopping_bag;
      case 'medical_services':
        return Icons.medical_services;
      case 'school':
        return Icons.school;
      case 'payments':
        return Icons.payments;
      case 'laptop_mac':
        return Icons.laptop_mac;
      case 'trending_up':
        return Icons.trending_up;
      case 'card_giftcard':
        return Icons.card_giftcard;
      case 'fitness_center':
        return Icons.fitness_center;
      case 'flight':
        return Icons.flight;
      case 'home':
        return Icons.home;
      case 'pets':
        return Icons.pets;
      case 'phone_android':
        return Icons.phone_android;
      case 'local_gas_station':
        return Icons.local_gas_station;
      default:
        return Icons.category;
    }
  }

  static const List<MapEntry<String, IconData>> availableIcons = [
    MapEntry('restaurant', Icons.restaurant),
    MapEntry('shopping_cart', Icons.shopping_cart),
    MapEntry('directions_car', Icons.directions_car),
    MapEntry('movie', Icons.movie),
    MapEntry('receipt_long', Icons.receipt_long),
    MapEntry('shopping_bag', Icons.shopping_bag),
    MapEntry('medical_services', Icons.medical_services),
    MapEntry('school', Icons.school),
    MapEntry('payments', Icons.payments),
    MapEntry('laptop_mac', Icons.laptop_mac),
    MapEntry('trending_up', Icons.trending_up),
    MapEntry('card_giftcard', Icons.card_giftcard),
    MapEntry('fitness_center', Icons.fitness_center),
    MapEntry('flight', Icons.flight),
    MapEntry('home', Icons.home),
    MapEntry('pets', Icons.pets),
    MapEntry('phone_android', Icons.phone_android),
    MapEntry('local_gas_station', Icons.local_gas_station),
  ];

  static const List<int> availableColors = CategoryPalette.colors;

  static bool isCustomIcon(String key) => key.startsWith(customIconPrefix);

  static String customIconValue(String key) =>
      key.substring(customIconPrefix.length);

  static String customIconKey(String value) =>
      '$customIconPrefix${value.trim()}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = Color(colorValue);
    final iconShape = shape ?? _readSelectedShape(ref);
    final customValue = isCustomIcon(iconKey)
        ? customIconValue(iconKey).trim()
        : '';

    return ClipPath(
      clipper: CategoryIconShapeClipper(iconShape, size),
      child: Container(
        width: size,
        height: size,
        color: color.withValues(alpha: 0.15),
        child: Center(
          child: customValue.isEmpty
              ? Icon(getIconData(iconKey), color: color, size: size * 0.55)
              : Text(
                  customValue,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: color,
                    fontSize: size * 0.65,
                    height: 1,
                  ),
                ),
        ),
      ),
    );
  }

  CategoryIconShape _readSelectedShape(WidgetRef ref) => ref.watch(
    appearancePreferencesProvider.select(
      (preferences) => preferences.categoryIconShape,
    ),
  );
}

class CategoryIconShapeClipper extends CustomClipper<Path> {
  final CategoryIconShape shape;
  final double size;

  const CategoryIconShapeClipper(this.shape, this.size);

  @override
  Path getClip(Size clipSize) {
    final rect = Offset.zero & clipSize;
    final path = Path();
    switch (shape) {
      case CategoryIconShape.circle:
        path.addOval(rect);
        break;
      case CategoryIconShape.square:
        path.addRect(rect);
        break;
      case CategoryIconShape.roundedSquare:
        path.addRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(size * 0.22)),
        );
        break;
      case CategoryIconShape.squircle:
        path.addPath(
          ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(size * 0.3),
          ).getOuterPath(rect),
          Offset.zero,
        );
        break;
      case CategoryIconShape.hexagon:
        path
          ..moveTo(size * 0.25, 0)
          ..lineTo(size * 0.75, 0)
          ..lineTo(size, size * 0.5)
          ..lineTo(size * 0.75, size)
          ..lineTo(size * 0.25, size)
          ..lineTo(0, size * 0.5)
          ..close();
        break;
      case CategoryIconShape.diamond:
        path
          ..moveTo(size * 0.5, 0)
          ..lineTo(size, size * 0.5)
          ..lineTo(size * 0.5, size)
          ..lineTo(0, size * 0.5)
          ..close();
        break;
    }
    return path;
  }

  @override
  bool shouldReclip(covariant CategoryIconShapeClipper oldClipper) =>
      oldClipper.shape != shape || oldClipper.size != size;
}
