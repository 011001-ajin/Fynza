import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/appearance_preferences.dart';
import '../../../../shared/models/category.dart';
import '../../../../shared/widgets/category_icon.dart';
import '../../../../shared/widgets/fluid_segmented_control.dart';

class CategoryFormData {
  final String name;
  final String icon;
  final int color;
  final bool isIncome;

  const CategoryFormData({
    required this.name,
    required this.icon,
    required this.color,
    required this.isIncome,
  });
}

class CategoryFormScreen extends StatefulWidget {
  final bool initialIsIncome;
  final Category? initialCategory;
  final CategoryIconShape iconShape;

  const CategoryFormScreen({
    super.key,
    this.initialIsIncome = false,
    this.initialCategory,
    this.iconShape = CategoryIconShape.roundedSquare,
  });

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CustomCategoryColorDialog extends StatefulWidget {
  final int initialColor;
  final CategoryIconShape iconShape;

  const _CustomCategoryColorDialog({
    required this.initialColor,
    required this.iconShape,
  });

  @override
  State<_CustomCategoryColorDialog> createState() =>
      _CustomCategoryColorDialogState();
}

class _CustomCategoryColorDialogState
    extends State<_CustomCategoryColorDialog> {
  late HSVColor _color;

  @override
  void initState() {
    super.initState();
    _color = HSVColor.fromColor(Color(widget.initialColor));
  }

  void _updateColor({double? hue, double? saturation, double? value}) {
    setState(() {
      _color = HSVColor.fromAHSV(
        1,
        hue ?? _color.hue,
        saturation ?? _color.saturation,
        value ?? _color.value,
      );
    });
  }

  String get _hexColor =>
      '#${_color.toColor().toARGB32().toRadixString(16).substring(2).toUpperCase()}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _color.toColor();

    return AlertDialog(
      title: const Text('Custom category color'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipPath(
                  clipper: CategoryIconShapeClipper(widget.iconShape, 48),
                  child: Container(width: 48, height: 48, color: color),
                ),
                const SizedBox(width: 12),
                Text(
                  _hexColor,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _ColorSlider(
              key: const Key('custom_category_hue_slider'),
              label: 'Hue',
              value: _color.hue,
              min: 0,
              max: 360,
              onChanged: (value) => _updateColor(hue: value),
            ),
            _ColorSlider(
              key: const Key('custom_category_saturation_slider'),
              label: 'Saturation',
              value: _color.saturation,
              min: 0,
              max: 1,
              onChanged: (value) => _updateColor(saturation: value),
            ),
            _ColorSlider(
              key: const Key('custom_category_brightness_slider'),
              label: 'Brightness',
              value: _color.value,
              min: 0,
              max: 1,
              onChanged: (value) => _updateColor(value: value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('apply_custom_category_color'),
          onPressed: () => Navigator.of(context).pop(color.toARGB32()),
          child: const Text('Apply color'),
        ),
      ],
    );
  }
}

class _ColorSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _ColorSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _customIconController;
  late String _selectedIcon;
  late int _selectedColor;
  late bool _isIncome;

  @override
  void initState() {
    super.initState();
    final category = widget.initialCategory;
    final categoryIcon = category?.icon;
    final initialCustomIcon =
        categoryIcon != null && CategoryIcon.isCustomIcon(categoryIcon)
        ? CategoryIcon.customIconValue(categoryIcon).trim()
        : null;
    _nameController = TextEditingController(text: category?.name ?? '');
    _customIconController = TextEditingController(
      text: initialCustomIcon ?? '',
    );
    _selectedIcon = initialCustomIcon != null
        ? CategoryIcon.customIconKey(initialCustomIcon)
        : categoryIcon ?? CategoryIcon.availableIcons.first.key;
    _selectedColor = category?.color ?? CategoryIcon.availableColors.first;
    _isIncome = category?.isIncome ?? widget.initialIsIncome;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customIconController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(
        CategoryFormData(
          name: _nameController.text.trim(),
          icon: _selectedIcon,
          color: _selectedColor,
          isIncome: _isIncome,
        ),
      );
    }
  }

  Future<void> _selectCustomColor() async {
    final selectedColor = await showDialog<int>(
      context: context,
      builder: (context) => _CustomCategoryColorDialog(
        initialColor: _selectedColor,
        iconShape: widget.iconShape,
      ),
    );
    if (selectedColor == null || !mounted) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedColor = selectedColor);
  }

  void _handleTypeSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 150) return;
    final nextIsIncome = velocity < 0;
    if (nextIsIncome == _isIncome) return;
    setState(() => _isIncome = nextIsIncome);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initialCategory != null;
    final presetColors = CategoryIcon.availableColors
        .take(CategoryIcon.availableColors.length - 1)
        .toList(growable: false);
    final isCustomColor = !presetColors.contains(_selectedColor);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit category' : 'New category'),
        actions: [
          IconButton(
            tooltip: isEditing ? 'Save changes' : 'Save category',
            icon: const Icon(Icons.check_rounded),
            onPressed: _submit,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: _handleTypeSwipe,
        child: FadingScrollBoundary(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Fluid Segmented Type Control
                  FluidSegmentedControl<bool>(
                    padding: EdgeInsets.zero,
                    enableSwipeNavigation: false,
                    items: const [false, true],
                    selectedItem: _isIncome,
                    onSelectedItemChanged: (val) {
                      setState(() {
                        _isIncome = val;
                      });
                    },
                    labelBuilder: (isInc) => isInc ? 'Income' : 'Expense',
                    iconBuilder: (isInc) => isInc
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                  ),
                  const SizedBox(height: 24),

                  // Category Name Input
                  Text(
                    'Category Name',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      letterSpacing: -0.1,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'e.g. Subscriptions, Groceries...',
                      prefixIcon: Icon(Icons.label_outline_rounded),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 28),

                  // Icon Picker Section
                  Text(
                    'Select Icon',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ...CategoryIcon.availableIcons.map((item) {
                        final isSelected = item.key == _selectedIcon;
                        return Semantics(
                          button: true,
                          selected: isSelected,
                          label: item.key,
                          child: Tooltip(
                            message: item.key,
                            child: ClipPath(
                              key: ValueKey(
                                'category-icon-option-${widget.iconShape.name}-${item.key}',
                              ),
                              clipper: CategoryIconShapeClipper(
                                widget.iconShape,
                                48,
                              ),
                              child: Material(
                                color: isSelected
                                    ? theme.colorScheme.primaryContainer
                                    : theme.colorScheme.surfaceContainerHigh,
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selectedIcon = item.key);
                                  },
                                  child: SizedBox.square(
                                    dimension: 48,
                                    child: Center(
                                      child: Icon(
                                        item.value,
                                        color: isSelected
                                            ? theme
                                                  .colorScheme
                                                  .onPrimaryContainer
                                            : theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      ChoiceChip(
                        key: const Key('custom_category_icon_option'),
                        label: const Text('Custom'),
                        selected: CategoryIcon.isCustomIcon(_selectedIcon),
                        onSelected: (selected) {
                          if (!selected) return;
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedIcon = CategoryIcon.customIconKey(
                              _customIconController.text,
                            );
                          });
                        },
                      ),
                    ],
                  ),
                  if (CategoryIcon.isCustomIcon(_selectedIcon)) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('category_custom_icon_field'),
                      controller: _customIconController,
                      onChanged: (value) {
                        setState(() {
                          _selectedIcon = CategoryIcon.customIconKey(value);
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'Your emoji or symbol',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter an emoji or symbol'
                          : null,
                    ),
                  ],
                  const SizedBox(height: 28),

                  // Color Picker Section
                  Text(
                    'Select Color',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      ...presetColors.indexed.map((entry) {
                        final index = entry.$1;
                        final colorValue = entry.$2;
                        final isSelected = colorValue == _selectedColor;
                        final color = Color(colorValue);

                        return ClipPath(
                          clipper: CategoryIconShapeClipper(
                            widget.iconShape,
                            48,
                          ),
                          child: IconButton(
                            tooltip: 'Color option ${index + 1}',
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedColor = colorValue);
                            },
                            style: IconButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              backgroundColor: color,
                              foregroundColor: color.computeLuminance() > 0.42
                                  ? theme.colorScheme.onSurface
                                  : AppTheme.pureWhite,
                            ),
                            icon: Icon(isSelected ? Icons.check : Icons.circle),
                          ),
                        );
                      }),
                      ClipPath(
                        clipper: CategoryIconShapeClipper(widget.iconShape, 48),
                        child: IconButton(
                          key: const Key('custom_category_color_button'),
                          tooltip: 'Custom color',
                          onPressed: _selectCustomColor,
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            backgroundColor: !isCustomColor
                                ? theme.colorScheme.surfaceContainerHigh
                                : Color(_selectedColor),
                            foregroundColor: !isCustomColor
                                ? theme.colorScheme.onSurfaceVariant
                                : Color(_selectedColor).computeLuminance() >
                                      0.42
                                ? theme.colorScheme.onSurface
                                : AppTheme.pureWhite,
                          ),
                          icon: Icon(
                            !isCustomColor
                                ? Icons.colorize_rounded
                                : Icons.check_rounded,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 36),

                  // Save Category Button
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.check),
                      label: Text(isEditing ? 'Save changes' : 'Save category'),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
