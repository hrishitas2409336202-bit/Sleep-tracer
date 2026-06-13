import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/app_theme.dart';
import '../providers/nutrition_provider.dart';
import '../models/nutrition_data.dart';
import '../widgets/glass_card.dart';
import '../widgets/macro_ring.dart';

/// Advanced Nutrition & Hydration Screen — macro tracking, circadian meal timings, interactive charts, and quick logs.
class NutritionScreen extends StatefulWidget {
  final bool showHeader;
  const NutritionScreen({super.key, this.showHeader = true});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> with SingleTickerProviderStateMixin {
  int _activeTab = 0; // 0: Macro Tracker, 1: Nutrition Analytics
  final _mealNameController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  String _selectedMealType = 'Breakfast';

  @override
  void dispose() {
    _mealNameController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  // ─── ADVANCED ADD MEAL BOTTOM SHEET ──────────────────────────────
  void _showAddMealBottomSheet(BuildContext context, NutritionProvider nutritionProv) {
    _mealNameController.clear();
    _caloriesController.clear();
    _proteinController.clear();
    _carbsController.clear();
    _fatController.clear();
    _selectedMealType = 'Breakfast';

    double proteinSliderVal = 20.0;
    double carbsSliderVal = 30.0;
    double fatSliderVal = 10.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final double computedCals = (proteinSliderVal * 4) + (carbsSliderVal * 4) + (fatSliderVal * 9);
            final bool isLateMeal = DateTime.now().hour >= 20; // 8 PM or later

            return Container(
              height: MediaQuery.of(context).size.height * 0.82,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLg)),
                border: Border.all(color: context.border),
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Log Food & Macros', style: context.headlineSmall.copyWith(fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: context.textMuted),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Predefined popular foods
                          Text('POPULAR QUICK LOGS', style: AppTheme.labelBold.copyWith(fontSize: 9)),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 64,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              children: [
                                _PredefinedFoodCard(
                                  name: 'Avocado Toast & Eggs',
                                  calories: 340,
                                  protein: 14,
                                  carbs: 28,
                                  fat: 16,
                                  type: MealType.breakfast,
                                  onTap: (name, p, c, f, type) {
                                    nutritionProv.addQuickMeal(name, type, p, c, f);
                                    Navigator.pop(context);
                                    _showLoggedSnackbar(context, name);
                                  },
                                ),
                                _PredefinedFoodCard(
                                  name: 'Grilled Salmon & Rice',
                                  calories: 480,
                                  protein: 38,
                                  carbs: 40,
                                  fat: 14,
                                  type: MealType.lunch,
                                  onTap: (name, p, c, f, type) {
                                    nutritionProv.addQuickMeal(name, type, p, c, f);
                                    Navigator.pop(context);
                                    _showLoggedSnackbar(context, name);
                                  },
                                ),
                                _PredefinedFoodCard(
                                  name: 'Whey Protein Shake',
                                  calories: 180,
                                  protein: 26,
                                  carbs: 8,
                                  fat: 2,
                                  type: MealType.snack,
                                  onTap: (name, p, c, f, type) {
                                    nutritionProv.addQuickMeal(name, type, p, c, f);
                                    Navigator.pop(context);
                                    _showLoggedSnackbar(context, name);
                                  },
                                ),
                                _PredefinedFoodCard(
                                  name: 'Mixed Berries & Greek Yogurt',
                                  calories: 220,
                                  protein: 18,
                                  carbs: 22,
                                  fat: 4,
                                  type: MealType.snack,
                                  onTap: (name, p, c, f, type) {
                                    nutritionProv.addQuickMeal(name, type, p, c, f);
                                    Navigator.pop(context);
                                    _showLoggedSnackbar(context, name);
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          Text('MEAL DETAIL & CATEGORY', style: AppTheme.labelBold.copyWith(fontSize: 9)),
                          const SizedBox(height: 10),
                          Row(
                            children: ['Breakfast', 'Lunch', 'Dinner', 'Snack'].map((type) {
                              final isSelected = _selectedMealType == type;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: GestureDetector(
                                    onTap: () => setSheetState(() => _selectedMealType = type),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        gradient: isSelected ? AppTheme.primaryGradient : null,
                                        color: isSelected ? null : context.surface,
                                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                                        border: Border.all(color: isSelected ? Colors.transparent : context.border),
                                      ),
                                      child: Center(
                                        child: Text(
                                          type,
                                          style: context.bodySmall.copyWith(
                                            color: isSelected ? Colors.white : context.textSecondary,
                                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

                          TextField(
                            controller: _mealNameController,
                            style: TextStyle(color: context.textPrimary, fontSize: 14),
                            decoration: _inputDeco('Meal Name (e.g. Chicken Caesar Wrap)', Icons.restaurant_menu_rounded),
                          ),
                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('ADJUST MACRO VALUES', style: AppTheme.labelBold.copyWith(fontSize: 9)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.royalBlue.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '${computedCals.round()} kcal',
                                  style: TextStyle(color: AppTheme.brightCyan, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Protein slider
                          _MacroSliderRow(
                            label: 'Protein',
                            value: proteinSliderVal,
                            max: 120,
                            unit: 'g',
                            color: AppTheme.royalBlue,
                            onChanged: (val) => setSheetState(() => proteinSliderVal = val),
                          ),
                          // Carbs slider
                          _MacroSliderRow(
                            label: 'Carbs',
                            value: carbsSliderVal,
                            max: 200,
                            unit: 'g',
                            color: AppTheme.brightCyan,
                            onChanged: (val) => setSheetState(() => carbsSliderVal = val),
                          ),
                          // Fat slider
                          _MacroSliderRow(
                            label: 'Fats',
                            value: fatSliderVal,
                            max: 80,
                            unit: 'g',
                            color: AppTheme.amber,
                            onChanged: (val) => setSheetState(() => fatSliderVal = val),
                          ),

                          const SizedBox(height: 16),
                          if (isLateMeal && _selectedMealType == 'Dinner') ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.danger.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                                border: Border.all(color: AppTheme.danger.withOpacity(0.25)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline_rounded, color: AppTheme.danger, size: 18),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Late Meal Warning: Logging a dinner past 8:00 PM is close to bedtime and may impair deep sleep recovery.',
                                      style: context.bodySmall.copyWith(color: AppTheme.danger, fontWeight: FontWeight.w500),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        boxShadow: AppTheme.glowShadow(AppTheme.royalBlue, blur: 16),
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          final name = _mealNameController.text.trim().isNotEmpty
                              ? _mealNameController.text.trim()
                              : 'Custom $_selectedMealType';
                          final typeEnum = MealType.values.firstWhere(
                            (e) => e.name.toLowerCase() == _selectedMealType.toLowerCase(),
                            orElse: () => MealType.snack,
                          );
                          nutritionProv.addQuickMeal(
                            name,
                            typeEnum,
                            proteinSliderVal.roundToDouble(),
                            carbsSliderVal.roundToDouble(),
                            fatSliderVal.roundToDouble(),
                          );
                          Navigator.pop(context);
                          _showLoggedSnackbar(context, name);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusFull)),
                        ),
                        child: const Text('Log Meal to Tracker', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showLoggedSnackbar(BuildContext context, String foodName) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Logged: $foodName 🍽️'),
        backgroundColor: AppTheme.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: context.textMuted, fontSize: 13),
      prefixIcon: Icon(icon, size: 16, color: AppTheme.royalBlue),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: context.surface.withOpacity(0.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: context.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: context.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppTheme.royalBlue, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nutritionProv = context.watch<NutritionProvider>();
    final consumed = nutritionProv.totalMacros;
    final target = nutritionProv.targets;

    final progressProtein = target.proteinTarget > 0 ? (consumed.protein / target.proteinTarget).clamp(0.0, 1.0) : 0.0;
    final progressCarbs = target.carbsTarget > 0 ? (consumed.carbs / target.carbsTarget).clamp(0.0, 1.0) : 0.0;
    final progressFat = target.fatTarget > 0 ? (consumed.fat / target.fatTarget).clamp(0.0, 1.0) : 0.0;
    final calRemaining = (target.calorieTarget - consumed.calories).clamp(0.0, target.calorieTarget).round();

    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, widget.showHeader ? 16 : 0, 20, 100),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            // ─── HEADER ─────────────────────────────────────────
            Row(
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        gradient: AppTheme.primaryGradient,
                      ),
                      child: const Icon(Icons.nightlight_round, color: Colors.white, size: 14),
                    ),
                    const SizedBox(width: 8),
                    Text('Ritz Sleep', style: context.titleMedium.copyWith(fontWeight: FontWeight.w800)),
                  ],
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.settings_outlined, size: 20, color: context.textMuted),
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          Text('Nutrition & Hydration', style: context.headlineMedium),
          const SizedBox(height: 4),
          Text('Fueling recovery and circadian efficiency', style: context.bodyMedium),
          const SizedBox(height: 20),

          // ─── TAB ROW SWITCHER ──────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.surface.withOpacity(0.6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: context.border),
            ),
            child: Row(
              children: [
                _buildSubTabButton(0, 'Macro Tracker', Icons.donut_large_rounded),
                _buildSubTabButton(1, 'Nutrition Trends', Icons.analytics_rounded),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ─── TAB RENDERING ─────────────────────────────────────────
          _activeTab == 0
              ? _buildMacroTrackerTab(nutritionProv, consumed, target, progressProtein, progressCarbs, progressFat, calRemaining)
              : _buildTrendsTab(nutritionProv),
        ],
      ),
    );

    if (!widget.showHeader) {
      return content;
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: content,
      ),
    );
  }

  Widget _buildSubTabButton(int index, String title, IconData icon) {
    final isActive = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() => _activeTab = index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: isActive ? AppTheme.primaryGradient : null,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isActive ? AppTheme.glowShadow(AppTheme.royalBlue, blur: 10) : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: isActive ? Colors.white : context.textSecondary),
              const SizedBox(width: 8),
              Text(
                title,
                style: context.bodySmall.copyWith(
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  color: isActive ? Colors.white : context.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── TAB 1: MACRO TRACKER VIEW ────────────────────────────────────
  Widget _buildMacroTrackerTab(
    NutritionProvider nutritionProv,
    MacroNutrients consumed,
    NutritionTargets target,
    double pProg,
    double cProg,
    double fProg,
    int calRemaining,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ring card
        Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              MacroRing(
                proteinProgress: pProg,
                carbsProgress: cProg,
                fatProgress: fProg,
                totalCalories: consumed.calories,
                targetCalories: target.calorieTarget,
                size: 210,
                showText: false,
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('CAL REMAINING', style: AppTheme.labelBold.copyWith(fontSize: 8)),
                  const SizedBox(height: 2),
                  Text(
                    '$calRemaining kcal',
                    style: context.headlineMedium.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'of ${target.calorieTarget.round()}',
                    style: context.bodySmall.copyWith(fontSize: 9),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Macro value metrics
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _MacroMetricLabel('PROTEIN', '${consumed.protein.round()}g / ${target.proteinTarget.round()}g', AppTheme.royalBlue),
            _MacroMetricLabel('CARBS', '${consumed.carbs.round()}g / ${target.carbsTarget.round()}g', AppTheme.brightCyan),
            _MacroMetricLabel('FATS', '${consumed.fat.round()}g / ${target.fatTarget.round()}g', AppTheme.amber),
          ],
        ),
        const SizedBox(height: 24),

        // ─── CIRCADIAN MEAL TIMELINE WIDGET ──────────────────────────
        _LabelRowWithCTA(
          label: 'CIRCADIAN MEAL TIMING OPTIMIZER',
          icon: Icons.access_time_rounded,
          cta: 'Timing Rules',
          onTap: () => _showMealTimingRules(context),
        ),
        const SizedBox(height: 10),
        _CircadianTimelineCard(meals: nutritionProv.meals),
        const SizedBox(height: 24),

        // ─── HYDRATION VISUALIZER CARD ────────────────────────────────
        _LabelRowWithCTA(
          label: 'DAILY HYDRATION INTAKE',
          icon: Icons.water_drop_rounded,
          cta: 'Reset Log',
          onTap: () {
            HapticFeedback.selectionClick();
            // Simulate reset
            nutritionProv.logWater(-nutritionProv.waterIntakeMl);
          },
        ),
        const SizedBox(height: 10),
        _HydrationWaveCard(
          waterMl: nutritionProv.waterIntakeMl,
          targetMl: NutritionProvider.dailyWaterTargetMl,
          onAddWater: (amount) => nutritionProv.logWater(amount),
        ),
        const SizedBox(height: 24),

        // ─── SLEEP IMPACT INSIGHT CARD ───────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.warning.withOpacity(0.08),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppTheme.warning, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Eating heavy carbs past 8 PM drops your Sleep Efficiency by 12%.',
                      style: context.bodyMedium.copyWith(color: context.textPrimary, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'High glycemic loads late at night prevent core temperature drops required for deep staging.',
                      style: context.bodySmall.copyWith(color: AppTheme.warning, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // ─── TODAY'S MEALS LIST ──────────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("TODAY'S LOGGED MEALS", style: AppTheme.labelBold),
            TextButton.icon(
              onPressed: () => _showAddMealBottomSheet(context, nutritionProv),
              icon: const Icon(Icons.add_rounded, size: 16, color: AppTheme.brightCyan),
              label: Text('Add Food', style: context.bodySmall.copyWith(color: AppTheme.brightCyan, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (nutritionProv.meals.isEmpty)
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.restaurant_menu_rounded, size: 36, color: context.textMuted.withOpacity(0.3)),
                  const SizedBox(height: 10),
                  Text('No meals logged today', style: context.bodyMedium),
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: nutritionProv.meals.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final meal = nutritionProv.meals[index];
              final color = _getMealColor(meal.typeLabel);
              return GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Center(
                        child: Text(meal.typeEmoji, style: const TextStyle(fontSize: 20)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(meal.name, style: context.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text(
                            'P: ${meal.macros.protein.round()}g  C: ${meal.macros.carbs.round()}g  F: ${meal.macros.fat.round()}g',
                            style: context.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${meal.macros.calories.round()} kcal', style: context.bodyLarge.copyWith(fontWeight: FontWeight.w700)),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            nutritionProv.removeMeal(meal.id);
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('Remove', style: context.bodySmall.copyWith(color: AppTheme.danger, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  // ─── TAB 2: NUTRITION TRENDS & ANALYTICS VIEW ──────────────────────
  Widget _buildTrendsTab(NutritionProvider nutritionProv) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Weekly Calorie intake card
        Text('WEEKLY CALORIE INTAKE', style: AppTheme.labelBold),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Daily Average', style: context.bodySmall),
                      Text('1,980 kcal / day', style: context.headlineMedium.copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                    child: Text('Active Fasting', style: AppTheme.labelBold.copyWith(color: AppTheme.success, fontSize: 9)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 180,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: 2800,
                    barTouchData: BarTouchData(enabled: true),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 700,
                      getDrawingHorizontalLine: (val) => FlLine(color: context.border.withOpacity(0.5), strokeWidth: 0.5),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (val, meta) {
                            const days = ['Wed', 'Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue'];
                            final idx = val.toInt();
                            if (idx >= 0 && idx < days.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(days[idx], style: context.bodySmall.copyWith(fontSize: 9)),
                              );
                            }
                            return const SizedBox();
                          },
                        ),
                      ),
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    barGroups: [
                      _makeGroupData(0, 1850),
                      _makeGroupData(1, 2100),
                      _makeGroupData(2, 1600),
                      _makeGroupData(3, 2400),
                      _makeGroupData(4, 2150),
                      _makeGroupData(5, 1900),
                      _makeGroupData(6, 1860),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Macro ratios card
        Text('MACRO RATIO DISTRIBUTION', style: AppTheme.labelBold),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              SizedBox(
                width: 110,
                height: 110,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 3,
                    centerSpaceRadius: 32,
                    sections: [
                      PieChartSectionData(color: AppTheme.royalBlue, value: 30, title: '30%', radius: 20, titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                      PieChartSectionData(color: AppTheme.brightCyan, value: 45, title: '45%', radius: 20, titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                      PieChartSectionData(color: AppTheme.amber, value: 25, title: '25%', radius: 20, titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 28),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RatioLegend(label: 'Protein (30%)', color: AppTheme.royalBlue, detail: '165g logged avg'),
                    const SizedBox(height: 10),
                    _RatioLegend(label: 'Carbohydrates (45%)', color: AppTheme.brightCyan, detail: '248g logged avg'),
                    const SizedBox(height: 10),
                    _RatioLegend(label: 'Fats (25%)', color: AppTheme.amber, detail: '61g logged avg'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Sleep & metabolic insights
        Text('METABOLIC & SLEEP INSIGHTS', style: AppTheme.labelBold),
        const SizedBox(height: 12),
        _buildInsightRow(
          icon: Icons.bedtime_rounded,
          iconColor: AppTheme.purple,
          title: 'Late Dining Correlation',
          desc: 'Dinners consumed within 130 mins of bedtime increased light sleep stage density by 14% and deferred melatonin release.',
        ),
        const Divider(height: 24),
        _buildInsightRow(
          icon: Icons.local_drink_rounded,
          iconColor: AppTheme.brightCyan,
          title: 'Hydration Recovery Efficiency',
          desc: 'Achieving 2200ml+ water target correlates with a 6 BPM reduction in average resting heart rate (RHR) during slow-wave stages.',
        ),
        const Divider(height: 24),
        _buildInsightRow(
          icon: Icons.energy_savings_leaf_rounded,
          iconColor: AppTheme.success,
          title: 'Fasting Window Sleep Index',
          desc: 'A 12-hour fasting window between dinner and breakfast improves autonomic sleep quality (HRV recovery) by 18%.',
        ),
      ],
    );
  }

  BarChartGroupData _makeGroupData(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          gradient: const LinearGradient(
            colors: [AppTheme.royalBlue, AppTheme.brightCyan],
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
          ),
          width: 14,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: 2800,
            color: context.surface.withOpacity(0.4),
          ),
        ),
      ],
    );
  }

  Widget _buildInsightRow({required IconData icon, required Color iconColor, required String title, required String desc}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              Text(desc, style: context.bodySmall.copyWith(height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }

  void _showMealTimingRules(BuildContext context) {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          side: BorderSide(color: context.border),
        ),
        title: Text('Circadian Meal Timing Rules', style: context.titleMedium.copyWith(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RuleItem(num: '1', rule: 'Finish dinner at least 3 hours before sleep to prevent body temperature elevation.'),
            const SizedBox(height: 10),
            _RuleItem(num: '2', rule: 'Avoid high-glycemic late snacks (sweets, simple carbs) as insulin spikes block melatonin pathways.'),
            const SizedBox(height: 10),
            _RuleItem(num: '3', rule: 'Align heavy calorie intakes with daytime hours when metabolic circadian sensitivity is optimal.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it', style: TextStyle(color: AppTheme.brightCyan)),
          ),
        ],
      ),
    );
  }

  Color _getMealColor(String type) {
    switch (type.toLowerCase()) {
      case 'breakfast': return AppTheme.brightCyan;
      case 'lunch': return AppTheme.amber;
      case 'dinner': return AppTheme.royalBlue;
      default: return AppTheme.purple;
    }
  }
}

// ─── HELPER SUB-COMPONENTS ──────────────────────────────────────────────────

class _MacroMetricLabel extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroMetricLabel(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppTheme.labelBold.copyWith(color: color, fontSize: 9)),
        const SizedBox(height: 4),
        Text(value, style: context.bodyMedium.copyWith(fontWeight: FontWeight.bold, color: context.textPrimary)),
      ],
    );
  }
}

class _LabelRowWithCTA extends StatelessWidget {
  final String label;
  final IconData icon;
  final String cta;
  final VoidCallback onTap;

  const _LabelRowWithCTA({required this.label, required this.icon, required this.cta, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: AppTheme.brightCyan),
            const SizedBox(width: 8),
            Text(label, style: AppTheme.labelBold),
          ],
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            cta,
            style: context.bodySmall.copyWith(
              color: AppTheme.brightCyan,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ),
      ],
    );
  }
}

class _MacroSliderRow extends StatelessWidget {
  final String label;
  final double value;
  final double max;
  final String unit;
  final Color color;
  final ValueChanged<double> onChanged;

  const _MacroSliderRow({
    required this.label,
    required this.value,
    required this.max,
    required this.unit,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: context.bodyMedium.copyWith(fontWeight: FontWeight.w500)),
              Text('${value.round()} / ${max.round()} $unit', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: color,
              inactiveTrackColor: context.surface,
              thumbColor: color,
              overlayColor: color.withOpacity(0.12),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: value,
              min: 0,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _PredefinedFoodCard extends StatelessWidget {
  final String name;
  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final MealType type;
  final Function(String, double, double, double, MealType) onTap;

  const _PredefinedFoodCard({
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.type,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onTap(name, protein, carbs, fat, type),
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        width: 140,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: context.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.bodySmall.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              '$calories kcal',
              style: TextStyle(color: AppTheme.brightCyan, fontSize: 10, fontWeight: FontWeight.bold),
            ),
            Text(
              'P:${protein.round()}g C:${carbs.round()}g F:${fat.round()}g',
              style: TextStyle(color: context.textMuted, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── MEAL TIMELINE PAINTER CARD ──────────────────────────────────────────────
class _CircadianTimelineCard extends StatelessWidget {
  final List<MealEntry> meals;

  const _CircadianTimelineCard({required this.meals});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Timeline View (6:00 - 24:00)', style: context.bodySmall.copyWith(fontWeight: FontWeight.bold)),
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(color: AppTheme.danger, shape: BoxShape.circle),
              ),
              Text('Fasting Rule: 8:00 PM cutoff', style: context.bodySmall.copyWith(fontSize: 9, color: AppTheme.danger)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            width: double.infinity,
            child: CustomPaint(
              painter: _TimelinePainter(meals: meals, borderClr: context.border, txtMuted: context.textMuted),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.success, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text('Metabolic Window (Normal)', style: context.bodySmall.copyWith(fontSize: 9)),
              const Spacer(),
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.danger, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text('Bedtime Disruptor (Late Dinner)', style: context.bodySmall.copyWith(fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  final List<MealEntry> meals;
  final Color borderClr;
  final Color txtMuted;

  _TimelinePainter({required this.meals, required this.borderClr, required this.txtMuted});

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = borderClr
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final double startY = size.height / 2;

    // Draw main timeline track
    canvas.drawLine(Offset(0, startY), Offset(size.width, startY), linePaint);

    // Draw pre-bedtime cutoff warning zone (e.g. from 20:00 to 24:00)
    // Map hour 6 to 0.0 and 24 to 1.0
    const double startHour = 6.0;
    const double endHour = 24.0;
    const double totalRange = endHour - startHour;

    const double warningHour = 20.0; // 8 PM
    final double warningStartFrac = (warningHour - startHour) / totalRange;
    final double warningStartX = warningStartFrac * size.width;

    final warningPaint = Paint()
      ..color = AppTheme.danger.withOpacity(0.18)
      ..style = PaintingStyle.fill;

    canvas.drawRect(
      Rect.fromLTRB(warningStartX, startY - 12, size.width, startY + 12),
      warningPaint,
    );

    // Cutoff divider
    final cutoffPaint = Paint()
      ..color = AppTheme.danger.withOpacity(0.5)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(warningStartX, startY - 18), Offset(warningStartX, startY + 18), cutoffPaint);

    // Label timings on the timeline (6:00, 12:00, 18:00, 20:00, 24:00)
    const labelHours = [6.0, 12.0, 18.0, 20.0, 24.0];
    for (final h in labelHours) {
      final double frac = (h - startHour) / totalRange;
      final double x = frac * size.width;

      // Draw vertical tick
      canvas.drawLine(Offset(x, startY - 4), Offset(x, startY + 4), linePaint);

      // Draw hour label text
      final label = '${h.toInt()}:00';
      final textSpan = TextSpan(
        text: label,
        style: TextStyle(
          color: h == 20.0 ? AppTheme.danger : txtMuted,
          fontSize: 8,
          fontWeight: h == 20.0 ? FontWeight.bold : FontWeight.normal,
        ),
      );
      final textPainter = TextPainter(text: textSpan, textDirection: TextDirection.ltr);
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, startY + 8));
    }

    // Plot meal logged markers
    for (final meal in meals) {
      final mealTime = meal.loggedAt;
      final double hourDecimal = mealTime.hour + (mealTime.minute / 60.0);
      if (hourDecimal < startHour || hourDecimal > endHour) continue;

      final double frac = (hourDecimal - startHour) / totalRange;
      final double x = frac * size.width;
      final bool isLate = hourDecimal >= 20.0;

      final Color mealColor = isLate ? AppTheme.danger : AppTheme.success;

      // Draw bubble marker
      final markerPaint = Paint()
        ..color = mealColor
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(x, startY), 6, markerPaint);

      // Core glow
      final glowPaint = Paint()
        ..color = mealColor.withOpacity(0.3)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, startY), 10, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter oldDelegate) => oldDelegate.meals != meals;
}

// ─── ADVANCED HYDRATION WATER CARD ───────────────────────────────────────────
class _HydrationWaveCard extends StatelessWidget {
  final int waterMl;
  final int targetMl;
  final ValueChanged<int> onAddWater;

  const _HydrationWaveCard({required this.waterMl, required this.targetMl, required this.onAddWater});

  @override
  Widget build(BuildContext context) {
    final double percent = (waterMl / targetMl).clamp(0.0, 1.0);
    final int remaining = (targetMl - waterMl).clamp(0, targetMl);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              // Wave visualization bubble
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.royalBlue.withOpacity(0.06),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.brightCyan.withOpacity(0.3), width: 1.5),
                ),
                child: ClipOval(
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      FractionallySizedBox(
                        widthFactor: 1.0,
                        heightFactor: percent,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppTheme.royalBlue, AppTheme.brightCyan],
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Text(
                          '${(percent * 100).round()}%',
                          style: TextStyle(
                            color: percent > 0.45 ? Colors.white : context.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$waterMl ml logged',
                      style: context.bodyLarge.copyWith(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      remaining == 0 ? 'Hydration Target Reached! 💧' : 'Remaining: $remaining ml',
                      style: context.bodySmall.copyWith(color: remaining == 0 ? AppTheme.success : context.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildWaterLogBtn(context, '+250ml', Icons.local_drink_rounded, 250),
              const SizedBox(width: 8),
              _buildWaterLogBtn(context, '+500ml', Icons.water_drop_rounded, 500),
              const SizedBox(width: 8),
              _buildWaterLogBtn(context, '+750ml', Icons.opacity_rounded, 750),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWaterLogBtn(BuildContext context, String text, IconData icon, int amt) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onAddWater(amt);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.brightCyan.withOpacity(0.08),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            border: Border.all(color: AppTheme.brightCyan.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppTheme.brightCyan, size: 14),
              const SizedBox(width: 6),
              Text(
                text,
                style: context.bodySmall.copyWith(color: AppTheme.brightCyan, fontWeight: FontWeight.bold, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatioLegend extends StatelessWidget {
  final String label;
  final Color color;
  final String detail;

  const _RatioLegend({required this.label, required this.color, required this.detail});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Text(label, style: context.bodySmall.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Text(detail, style: TextStyle(color: context.textMuted, fontSize: 10)),
        ),
      ],
    );
  }
}

class _RuleItem extends StatelessWidget {
  final String num;
  final String rule;

  const _RuleItem({required this.num, required this.rule});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: const BoxDecoration(color: AppTheme.brightCyan, shape: BoxShape.circle),
          child: Center(
            child: Text(num, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(rule, style: context.bodySmall.copyWith(height: 1.4)),
        ),
      ],
    );
  }
}
