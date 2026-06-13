import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/workout_provider.dart';
import '../widgets/glass_card.dart';

/// Advanced Workout Calendar Screen with HRV integration, timeline, muscle heatmap,
/// weekly volume chart, recovery ring, and add-workout dialog.
class WorkoutScheduleScreen extends StatefulWidget {
  const WorkoutScheduleScreen({super.key});

  @override
  State<WorkoutScheduleScreen> createState() => _WorkoutScheduleScreenState();
}

class _WorkoutScheduleScreenState extends State<WorkoutScheduleScreen>
    with TickerProviderStateMixin {
  // ── State ──────────────────────────────────────────────────────────
  int _selectedIndex = 2; // Wednesday default
  bool _dedicatedRestDays = false;
  bool _showVolumeChart = true;

  late AnimationController _pulseController;
  late AnimationController _fadeController;
  late Animation<double> _pulseAnim;
  late Animation<double> _fadeAnim;

  final List<String> _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final List<int> _dates = [14, 15, 16, 17, 18, 19, 20];

  // Per-day HRV insight text
  final Map<String, String> _dayInsight = {
    'Mon': 'Peak HRV window 6–9 AM. Ideal for heavy compound lifts.',
    'Tue': 'HRV dip detected. HIIT cleared but monitor fatigue.',
    'Wed': 'Recovery-grade HRV. Lower body work well tolerated.',
    'Thu': 'HRV rebounding. Steady-state aerobic recommended.',
    'Fri': 'Full-power window. Max effort compound session optimal.',
    'Sat': 'Low HRV — prioritise active recovery or full rest.',
    'Sun': 'HRV normalising. Yoga & mobility safe.',
  };

  final Map<String, Color> _dayRecoveryColor = {
    'Mon': AppTheme.success,
    'Tue': AppTheme.amber,
    'Wed': AppTheme.success,
    'Thu': AppTheme.brightCyan,
    'Fri': AppTheme.success,
    'Sat': AppTheme.danger,
    'Sun': AppTheme.brightCyan,
  };

  // Muscle groups targeted per day (for heatmap)
  final Map<String, List<String>> _muscleGroups = {
    'Mon': ['Chest', 'Shoulders', 'Triceps', 'Core'],
    'Tue': ['Full Body', 'Glutes', 'Core'],
    'Wed': ['Quads', 'Hamstrings', 'Glutes', 'Calves'],
    'Thu': ['Cardiovascular', 'Legs'],
    'Fri': ['Chest', 'Back', 'Legs', 'Core'],
    'Sat': [],
    'Sun': ['Full Body', 'Flexibility'],
  };

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  String get _selectedDay => _days[_selectedIndex];

  void _changeDay(int index) {
    HapticFeedback.selectionClick();
    setState(() => _selectedIndex = index);
    _fadeController
      ..reset()
      ..forward();
  }

  @override
  Widget build(BuildContext context) {
    final workoutProv = context.watch<WorkoutProvider>();
    final recovery = workoutProv.recoveryScore;
    final sessions = workoutProv.schedule[_selectedDay] ?? [];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        automaticallyImplyLeading: Navigator.canPop(context),
        iconTheme: IconThemeData(color: context.textPrimary),
        title: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Workout Calendar',
                    style: AppTheme.titleMedium
                        .copyWith(fontWeight: FontWeight.bold, color: context.textPrimary)),
                Text('Week of Jun 14–20',
                    style: AppTheme.bodySmall.copyWith(color: context.textMuted)),
              ],
            ),
            const Spacer(),
            // Volume / Rest toggle
            GestureDetector(
              onTap: () => setState(() => _showVolumeChart = !_showVolumeChart),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.royalBlue.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(color: AppTheme.royalBlue.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(_showVolumeChart ? Icons.bar_chart_rounded : Icons.self_improvement_rounded,
                        size: 14, color: AppTheme.royalBlue),
                    const SizedBox(width: 4),
                    Text(_showVolumeChart ? 'Volume' : 'Muscle',
                        style: AppTheme.bodySmall
                            .copyWith(color: AppTheme.royalBlue, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _showAddWorkoutSheet(context, workoutProv),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  shape: BoxShape.circle,
                  boxShadow: AppTheme.glowShadow(AppTheme.royalBlue, blur: 10),
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── WEEK CALENDAR STRIP ─────────────────────────────
                _buildWeekCalendar(workoutProv),
                const SizedBox(height: 16),

                // ── STATS ROW ────────────────────────────────────────
                _buildStatsRow(recovery),
                const SizedBox(height: 16),

                // ── HRV INSIGHT CARD ─────────────────────────────────
                _buildHrvInsightCard(),
                const SizedBox(height: 20),

                // ── VOLUME CHART or MUSCLE HEATMAP ───────────────────
                _showVolumeChart
                    ? _buildWeeklyVolumeChart(workoutProv)
                    : _buildMuscleHeatmap(),
                const SizedBox(height: 20),

                // ── TIMELINE SCHEDULE ────────────────────────────────
                Row(
                  children: [
                    Text('TIMELINE SCHEDULE', style: AppTheme.labelBold),
                    const Spacer(),
                    Text('$_selectedDay', style: AppTheme.labelBold.copyWith(color: AppTheme.textMuted)),
                  ],
                ),
                const SizedBox(height: 12),

                if (_dedicatedRestDays || sessions.isEmpty)
                  _buildRestDayCard()
                else
                  _buildTimeline(sessions, workoutProv),

                const SizedBox(height: 20),

                // ── RECOVERY RING CARD ───────────────────────────────
                _buildRecoveryRingCard(recovery),
                const SizedBox(height: 14),

                // ── DEDICATED REST DAYS TOGGLE ───────────────────────
                _buildRestDayToggle(),
                const SizedBox(height: 24),

                // ── SAVE SCHEDULE BUTTON ─────────────────────────────
                _buildSaveButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── WEEK CALENDAR ────────────────────────────────────────────────────
  Widget _buildWeekCalendar(WorkoutProvider prov) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: context.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (i) {
          final day = _days[i];
          final date = _dates[i];
          final isSelected = _selectedIndex == i;
          final hasSessions = (prov.schedule[day] ?? []).isNotEmpty;
          final dayColor = _dayRecoveryColor[day] ?? AppTheme.textMuted;

          return GestureDetector(
            onTap: () => _changeDay(i),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  day[0],
                  style: AppTheme.bodySmall.copyWith(
                    color: isSelected ? AppTheme.royalBlue : context.textMuted,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isSelected ? AppTheme.primaryGradient : null,
                    color: isSelected ? null : Colors.transparent,
                    boxShadow: isSelected
                        ? AppTheme.glowShadow(AppTheme.royalBlue, blur: 12)
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      '$date',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : context.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                // Recovery dot indicator
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasSessions ? dayColor : Colors.transparent,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ── STATS ROW ─────────────────────────────────────────────────────────
  Widget _buildStatsRow(int recovery) {
    final prov = context.read<WorkoutProvider>();
    final sessions = prov.schedule[_selectedDay] ?? [];
    final completed = sessions.where((s) => s.isCompleted).length;
    final totalDuration = sessions.fold<int>(0, (sum, s) => sum + s.duration);

    return Row(
      children: [
        _statChip(Icons.check_circle_rounded, '$completed/${sessions.length}',
            'Done', AppTheme.success),
        const SizedBox(width: 10),
        _statChip(Icons.timer_rounded, '${totalDuration}m', 'Volume', AppTheme.royalBlue),
        const SizedBox(width: 10),
        _statChip(Icons.favorite_rounded, '$recovery%', 'Recovery', AppTheme.pink),
        const SizedBox(width: 10),
        _statChip(Icons.local_fire_department_rounded, '${prov.dailyExpenditure[_selectedDay] ?? 0}',
            'kcal', AppTheme.amber),
      ],
    );
  }

  Widget _statChip(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 15),
            const SizedBox(height: 4),
            Text(value,
                style: AppTheme.bodySmall
                    .copyWith(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
            Text(label, style: AppTheme.bodySmall.copyWith(fontSize: 9)),
          ],
        ),
      ),
    );
  }

  // ── HRV INSIGHT CARD ─────────────────────────────────────────────────
  Widget _buildHrvInsightCard() {
    final color = _dayRecoveryColor[_selectedDay] ?? AppTheme.success;
    final insight = _dayInsight[_selectedDay] ?? '';
    final hrvScore = {'Mon': 68, 'Tue': 54, 'Wed': 72, 'Thu': 63, 'Fri': 75, 'Sat': 41, 'Sun': 61};
    final hrv = hrvScore[_selectedDay] ?? 60;

    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.06),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(color: color.withOpacity(0.35)),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.05 * _pulseAnim.value),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.monitor_heart_rounded, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('HRV INSIGHT • $_selectedDay',
                            style: AppTheme.labelBold.copyWith(color: color, fontSize: 9)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                          ),
                          child: Text('HRV $hrv ms',
                              style: AppTheme.bodySmall.copyWith(
                                  color: color, fontWeight: FontWeight.bold, fontSize: 10)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(insight,
                        style: AppTheme.bodyMedium
                            .copyWith(color: context.textPrimary, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── WEEKLY VOLUME CHART ───────────────────────────────────────────────
  Widget _buildWeeklyVolumeChart(WorkoutProvider prov) {
    final maxCal = prov.dailyExpenditure.values.reduce(max).toDouble();
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('WEEKLY BURN', style: AppTheme.labelBold),
              const Spacer(),
              Text('${prov.totalWeeklyCalories} kcal total',
                  style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.brightCyan, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _days.asMap().entries.map((e) {
                final i = e.key;
                final day = e.value;
                final cal = prov.dailyExpenditure[day] ?? 0;
                final frac = cal / maxCal;
                final isSelected = i == _selectedIndex;
                final barColor = isSelected ? AppTheme.royalBlue : AppTheme.brightCyan.withOpacity(0.4);

                return Expanded(
                  child: GestureDetector(
                    onTap: () => _changeDay(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (isSelected)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$cal',
                                style: AppTheme.bodySmall.copyWith(
                                    color: AppTheme.royalBlue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 8),
                              ),
                            ),
                          const SizedBox(height: 2),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            height: max(4, frac * 60),
                            decoration: BoxDecoration(
                              color: barColor,
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: isSelected
                                  ? AppTheme.glowShadow(AppTheme.royalBlue, blur: 8)
                                  : [],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(day[0],
                              style: AppTheme.bodySmall.copyWith(
                                  fontSize: 9,
                                  color: isSelected
                                      ? AppTheme.royalBlue
                                      : context.textMuted)),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── MUSCLE HEATMAP ────────────────────────────────────────────────────
  Widget _buildMuscleHeatmap() {
    final muscles = _muscleGroups[_selectedDay] ?? [];
    final allMuscles = ['Chest', 'Back', 'Shoulders', 'Biceps', 'Triceps',
      'Core', 'Quads', 'Hamstrings', 'Glutes', 'Calves',
      'Full Body', 'Cardiovascular', 'Flexibility'];
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('MUSCLE TARGET MAP', style: AppTheme.labelBold),
          const SizedBox(height: 4),
          Text('Muscles activated on $_selectedDay',
              style: AppTheme.bodySmall.copyWith(color: context.textMuted)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allMuscles.map((m) {
              final active = muscles.contains(m);
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: active
                      ? AppTheme.royalBlue.withOpacity(0.2)
                      : context.surfaceElevated.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(
                    color: active
                        ? AppTheme.royalBlue.withOpacity(0.6)
                        : context.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (active) ...[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: AppTheme.royalBlue),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(m,
                        style: AppTheme.bodySmall.copyWith(
                          color: active ? AppTheme.royalBlue : context.textMuted,
                          fontWeight:
                              active ? FontWeight.bold : FontWeight.normal,
                          fontSize: 11,
                        )),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── TIMELINE ──────────────────────────────────────────────────────────
  Widget _buildTimeline(List<ScheduledWorkout> sessions, WorkoutProvider prov) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sessions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = sessions[index];
        final isLast = index == sessions.length - 1;
        return GestureDetector(
          onTap: () => _showWorkoutDetailSheet(context, item, prov),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Time stamp
              SizedBox(
                width: 48,
                child: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    item.time,
                    style: AppTheme.bodySmall.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        color: context.textMuted),
                    textAlign: TextAlign.right,
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Dot + line
              Column(
                children: [
                  const SizedBox(height: 14),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: item.isCompleted ? AppTheme.success : AppTheme.royalBlue,
                      border: Border.all(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          width: 2),
                      boxShadow: AppTheme.glowShadow(
                          item.isCompleted ? AppTheme.success : AppTheme.royalBlue,
                          blur: 8),
                    ),
                  ),
                  if (!isLast)
                    Container(width: 2, height: 56, color: context.border),
                ],
              ),
              const SizedBox(width: 12),

              // Card
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 2),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: item.isCompleted
                        ? AppTheme.success.withOpacity(0.06)
                        : context.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: item.isCompleted
                          ? AppTheme.success.withOpacity(0.3)
                          : context.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (item.isCompleted
                                  ? AppTheme.success
                                  : _intensityColor(item.intensity))
                              .withOpacity(0.12),
                          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Icon(
                          _activityIcon(item.activity),
                          color: item.isCompleted
                              ? AppTheme.success
                              : _intensityColor(item.intensity),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.activity,
                              style: AppTheme.bodyLarge.copyWith(
                                fontWeight: FontWeight.bold,
                                color: item.isCompleted
                                    ? context.textMuted
                                    : context.textPrimary,
                                decoration: item.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                _pill('${item.duration}m', AppTheme.royalBlue),
                                const SizedBox(width: 5),
                                _pill(item.intensity,
                                    _intensityColor(item.intensity)),
                                const SizedBox(width: 5),
                                _pill(
                                    '~${(item.duration * 8)} kcal',
                                    AppTheme.amber),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Action
                      if (item.isCompleted)
                        const Icon(Icons.check_circle_rounded,
                            color: AppTheme.success, size: 22)
                      else
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            prov.toggleWorkoutCompletion(_selectedDay, item.id);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusFull),
                            ),
                            child: const Text('Start',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      ),
      child: Text(text,
          style: AppTheme.bodySmall.copyWith(
              color: color, fontSize: 9, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildRestDayCard() {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          children: [
            AnimatedBuilder(
              animation: _pulseAnim,
              builder: (_, child) => Transform.scale(
                scale: _pulseAnim.value,
                child: child,
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.amber.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.spa_rounded, color: AppTheme.amber, size: 36),
              ),
            ),
            const SizedBox(height: 14),
            Text('Rest & Rebuild Day',
                style: AppTheme.titleMedium.copyWith(
                    fontWeight: FontWeight.bold, color: AppTheme.amber)),
            const SizedBox(height: 4),
            Text('Autonomic recovery prioritised — sleep quality will improve.',
                style: AppTheme.bodySmall.copyWith(color: context.textMuted),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  // ── RECOVERY RING CARD ────────────────────────────────────────────────
  Widget _buildRecoveryRingCard(int recovery) {
    final color = recovery >= 75
        ? AppTheme.success
        : recovery >= 50
            ? AppTheme.amber
            : AppTheme.danger;
    final label = recovery >= 75
        ? 'Excellent — Peak performance window'
        : recovery >= 50
            ? 'Good — Moderate intensity recommended'
            : 'Low — Prioritise recovery today';

    return GlassCard(
      glowColor: color,
      child: Row(
        children: [
          // Ring painter
          SizedBox(
            width: 64,
            height: 64,
            child: CustomPaint(
              painter: _RecoveryRingPainter(
                  recovery / 100, color, context.border),
              child: Center(
                child: Text('$recovery%',
                    style: AppTheme.bodySmall.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AUTONOMIC RECOVERY',
                    style: AppTheme.labelBold.copyWith(color: color, fontSize: 9)),
                const SizedBox(height: 4),
                Text(label,
                    style: AppTheme.bodyMedium
                        .copyWith(color: context.textPrimary, fontSize: 12)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  child: LinearProgressIndicator(
                    value: recovery / 100,
                    backgroundColor: context.border,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── REST TOGGLE ────────────────────────────────────────────────────────
  Widget _buildRestDayToggle() {
    return GlassCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppTheme.amber.withOpacity(0.12),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Icon(Icons.hotel_rounded,
                color: _dedicatedRestDays
                    ? AppTheme.amber
                    : context.textMuted,
                size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dedicated Recovery Days',
                    style: AppTheme.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary)),
                const SizedBox(height: 2),
                Text('Skip training to optimise sleep cycles',
                    style: AppTheme.bodySmall.copyWith(color: context.textMuted)),
              ],
            ),
          ),
          Switch(
            value: _dedicatedRestDays,
            activeColor: AppTheme.amber,
            activeTrackColor: AppTheme.amber.withOpacity(0.3),
            inactiveTrackColor: context.border,
            onChanged: (v) {
              HapticFeedback.lightImpact();
              setState(() => _dedicatedRestDays = v);
            },
          ),
        ],
      ),
    );
  }

  // ── SAVE BUTTON ────────────────────────────────────────────────────────
  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          boxShadow: AppTheme.glowShadow(AppTheme.royalBlue, blur: 18),
        ),
        child: ElevatedButton.icon(
          onPressed: () {
            HapticFeedback.mediumImpact();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(children: [
                  Icon(Icons.check_circle_rounded, color: Colors.white),
                  SizedBox(width: 10),
                  Text('Schedule synced to your wearable ✅'),
                ]),
                backgroundColor: AppTheme.success,
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusFull)),
          ),
          icon: const Icon(Icons.save_rounded, color: Colors.white, size: 18),
          label: const Text('Save & Sync Schedule',
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
        ),
      ),
    );
  }

  // ── WORKOUT DETAIL BOTTOM SHEET ───────────────────────────────────────
  void _showWorkoutDetailSheet(
      BuildContext context, ScheduledWorkout item, WorkoutProvider prov) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(AppTheme.radiusMd)),
          border: Border.all(color: context.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: context.border,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _intensityColor(item.intensity).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Icon(_activityIcon(item.activity),
                      color: _intensityColor(item.intensity), size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.activity,
                          style: AppTheme.titleMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: context.textPrimary)),
                      Text('$_selectedDay · ${item.time}',
                          style: AppTheme.bodySmall
                              .copyWith(color: context.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Detail stats grid
            Row(
              children: [
                _detailStat('Duration', '${item.duration} min',
                    Icons.timer_rounded, AppTheme.royalBlue),
                _detailStat('Intensity', item.intensity,
                    Icons.speed_rounded, _intensityColor(item.intensity)),
                _detailStat('Est. Burn', '${item.duration * 8} kcal',
                    Icons.local_fire_department_rounded, AppTheme.amber),
                _detailStat('Heart Rate', '${_intensityHR(item.intensity)} bpm',
                    Icons.favorite_rounded, AppTheme.pink),
              ],
            ),
            const SizedBox(height: 20),
            // Intensity bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Effort Intensity',
                        style: AppTheme.bodySmall.copyWith(color: context.textMuted)),
                    Text(item.intensity,
                        style: AppTheme.bodySmall.copyWith(
                            color: _intensityColor(item.intensity),
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  child: LinearProgressIndicator(
                    value: _intensityFraction(item.intensity),
                    backgroundColor: context.border,
                    valueColor: AlwaysStoppedAnimation(
                        _intensityColor(item.intensity)),
                    minHeight: 8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: Icon(
                        item.isCompleted
                            ? Icons.remove_circle_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 16),
                    label: Text(item.isCompleted ? 'Mark Incomplete' : 'Mark Done'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: context.border),
                      foregroundColor: context.textPrimary,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusFull)),
                    ),
                    onPressed: () {
                      prov.toggleWorkoutCompletion(_selectedDay, item.id);
                      Navigator.pop(context);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusFull),
                    ),
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.play_arrow_rounded,
                          color: Colors.white, size: 16),
                      label: const Text('Start Now',
                          style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusFull)),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailStat(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 4),
          Text(value,
              style: AppTheme.bodySmall.copyWith(
                  color: context.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 11)),
          Text(label, style: AppTheme.bodySmall.copyWith(fontSize: 9)),
        ],
      ),
    );
  }

  // ── ADD WORKOUT SHEET ─────────────────────────────────────────────────
  void _showAddWorkoutSheet(BuildContext context, WorkoutProvider prov) {
    String selectedType = 'Strength';
    String selectedIntensity = 'Moderate';
    int duration = 45;
    final types = ['Strength', 'Cardio', 'HIIT', 'Yoga', 'Cycling', 'Mobility'];
    final intensities = ['Low', 'Moderate', 'High', 'Peak'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppTheme.radiusMd)),
              border: Border.all(color: context.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                        color: context.border,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Add Workout — $_selectedDay',
                    style: AppTheme.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary)),
                const SizedBox(height: 16),

                Text('WORKOUT TYPE', style: AppTheme.labelBold),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: types.map((t) {
                    final sel = t == selectedType;
                    return GestureDetector(
                      onTap: () => setSheet(() => selectedType = t),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: sel
                              ? AppTheme.royalBlue.withOpacity(0.2)
                              : context.surfaceElevated.withOpacity(0.4),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusFull),
                          border: Border.all(
                              color: sel
                                  ? AppTheme.royalBlue
                                  : context.border),
                        ),
                        child: Text(t,
                            style: AppTheme.bodySmall.copyWith(
                                color: sel
                                    ? AppTheme.royalBlue
                                    : context.textMuted,
                                fontWeight: FontWeight.w600)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                Text('INTENSITY', style: AppTheme.labelBold),
                const SizedBox(height: 8),
                Row(
                  children: intensities.map((intensity) {
                    final sel = intensity == selectedIntensity;
                    final c = _intensityColor(intensity);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            setSheet(() => selectedIntensity = intensity),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: sel ? c.withOpacity(0.15) : Colors.transparent,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSm),
                            border: Border.all(
                                color: sel ? c : context.border),
                          ),
                          child: Column(
                            children: [
                              Container(
                                  width: 8, height: 8,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: sel ? c : context.border)),
                              const SizedBox(height: 4),
                              Text(intensity,
                                  style: AppTheme.bodySmall.copyWith(
                                      color: sel ? c : context.textMuted,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Text('DURATION', style: AppTheme.labelBold),
                    const Spacer(),
                    Text('$duration min',
                        style: AppTheme.bodySmall.copyWith(
                            color: AppTheme.royalBlue,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                Slider(
                  value: duration.toDouble(),
                  min: 10,
                  max: 120,
                  divisions: 22,
                  activeColor: AppTheme.royalBlue,
                  inactiveColor: context.border,
                  onChanged: (v) => setSheet(() => duration = v.round()),
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusFull),
                      boxShadow:
                          AppTheme.glowShadow(AppTheme.royalBlue, blur: 12),
                    ),
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.add_rounded,
                          color: Colors.white, size: 18),
                      label: const Text('Add to Schedule',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusFull)),
                      ),
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        prov.logWorkout(selectedType, duration);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                '$selectedType added to $_selectedDay! 💪'),
                            backgroundColor: AppTheme.success,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusMd)),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── HELPERS ────────────────────────────────────────────────────────────
  Color _intensityColor(String intensity) {
    switch (intensity.toLowerCase()) {
      case 'low': return AppTheme.brightCyan;
      case 'moderate': return AppTheme.success;
      case 'zone 2': return AppTheme.success;
      case 'high': return AppTheme.amber;
      case 'peak': return AppTheme.danger;
      default: return AppTheme.royalBlue;
    }
  }

  double _intensityFraction(String intensity) {
    switch (intensity.toLowerCase()) {
      case 'low': return 0.25;
      case 'zone 2': return 0.35;
      case 'moderate': return 0.5;
      case 'high': return 0.75;
      case 'peak': return 1.0;
      default: return 0.5;
    }
  }

  int _intensityHR(String intensity) {
    switch (intensity.toLowerCase()) {
      case 'low': return 95;
      case 'zone 2': return 128;
      case 'moderate': return 138;
      case 'high': return 155;
      case 'peak': return 172;
      default: return 135;
    }
  }

  IconData _activityIcon(String activity) {
    final l = activity.toLowerCase();
    if (l.contains('run') || l.contains('cardio')) return Icons.directions_run_rounded;
    if (l.contains('cycl') || l.contains('bike')) return Icons.directions_bike_rounded;
    if (l.contains('yoga') || l.contains('stretch') || l.contains('mobility'))
      return Icons.self_improvement_rounded;
    if (l.contains('hiit')) return Icons.bolt_rounded;
    return Icons.fitness_center_rounded;
  }
}

// ── RECOVERY RING PAINTER ─────────────────────────────────────────────────
class _RecoveryRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  _RecoveryRingPainter(this.progress, this.color, this.trackColor);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = min(cx, cy) - 5;
    const strokeW = 6.0;
    const startAngle = -pi / 2;

    // Track
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()
        ..color = trackColor.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

    // Progress arc
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: radius),
      startAngle,
      2 * pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RecoveryRingPainter old) =>
      old.progress != progress || old.color != color;
}
