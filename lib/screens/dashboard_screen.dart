import 'package:material_ui/material_ui.dart';

import '../providers/fitai_provider.dart';
import '../theme/fitai_theme.dart';
import '../widgets/dashboard_cards.dart';
import '../widgets/design_system/fitai_components.dart';
import '../widgets/energy_calculation_sheet.dart';
import '../widgets/goal_selector_sheet.dart';
import 'add_food_screen.dart';
import 'ai_coach_screen.dart';
import 'analytics_screen.dart';
import 'profile_screen.dart';
import 'running_screen.dart';
import 'workout_screen.dart';

/// Main FitAI dashboard displaying user metrics, goals, activities, and quick actions.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.onSelectTab});

  final ValueChanged<int>? onSelectTab;

  void _openScreen(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _goToRunning(BuildContext context) {
    if (onSelectTab != null) {
      onSelectTab!(1);
    } else {
      _openScreen(context, const RunningScreen());
    }
  }

  void _goToWorkout(BuildContext context) {
    if (onSelectTab != null) {
      onSelectTab!(2);
    } else {
      _openScreen(context, const WorkoutScreen());
    }
  }

  void _goToAiCoach(BuildContext context) {
    if (onSelectTab != null) {
      onSelectTab!(4);
    } else {
      _openScreen(context, const AiCoachScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = FitAiScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: FitAiColors.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                color: FitAiColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    FitAiTheme.brandName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                  Text(
                    FitAiTheme.tagline,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: FitAiColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('appbar_analytics_button'),
            tooltip: 'Analitik Progres',
            icon: const Icon(
              Icons.insights_rounded,
              color: FitAiColors.primary,
            ),
            onPressed: () => _openScreen(context, const AnalyticsScreen()),
          ),
          IconButton(
            key: const Key('appbar_profile_button'),
            tooltip: provider.hasProfile ? 'Edit Profil' : 'Buat Profil',
            icon: Icon(
              provider.hasProfile
                  ? Icons.account_circle_outlined
                  : Icons.person_add_alt_1_outlined,
              color: FitAiColors.primary,
            ),
            onPressed: () => _openScreen(context, const ProfileScreen()),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody(context, provider)),
    );
  }

  Widget _buildBody(BuildContext context, FitAiProvider provider) {
    if (provider.isLoading) {
      return const LoadingState();
    }

    if (provider.errorMessage != null) {
      return ErrorState(
        message: provider.errorMessage!,
        onRetry: provider.load,
      );
    }

    final estimate = provider.energyEstimate;

    return RefreshIndicator(
      color: FitAiColors.primary,
      backgroundColor: FitAiColors.surfaceElevated,
      onRefresh: provider.load,
      child: ListView(
        key: const Key('dashboard_scroll_view'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          DashboardHeaderCard(
            now: provider.now,
            profile: provider.profile,
            onProfileTap: () => _openScreen(context, const ProfileScreen()),
          ),
          if (!provider.hasProfile) ...[
            const SizedBox(height: 14),
            NewUserProfilePromptCard(
              onCreateProfile: () =>
                  _openScreen(context, const ProfileScreen()),
            ),
          ],
          const SizedBox(height: 18),
          QuickActionsSection(
            onStartRunning: () => _goToRunning(context),
            onStartWorkout: () => _goToWorkout(context),
            onAddFood: () => _openScreen(context, const AddFoodScreen()),
            onAskAiCoach: () => _goToAiCoach(context),
          ),
          const SizedBox(height: 18),
          DailyActivitySummaryCard(
            summary: provider.todayActivitySummary,
            onStartRunning: () => _goToRunning(context),
            onStartWorkout: () => _goToWorkout(context),
          ),
          const SizedBox(height: 16),
          DailyNutritionCard(
            nutrition: provider.todayNutritionSummary,
            todayFoodEntries: provider.todayFoodEntries,
            estimate: estimate,
            onAddFood: () => _openScreen(context, const AddFoodScreen()),
            onEditFood: (entry) =>
                _openScreen(context, AddFoodScreen(existingEntry: entry)),
            onDeleteFood: provider.deleteFoodEntry,
            onSetupProfile: () => _openScreen(context, const ProfileScreen()),
          ),
          const SizedBox(height: 16),
          FitnessGoalsCard(
            profile: provider.profile,
            estimate: estimate,
            activitySummary: provider.todayActivitySummary,
            nutritionSummary: provider.todayNutritionSummary,
            activityProgress: provider.activityProgress,
            nutritionProgress: provider.nutritionProgress,
            onChangeGoal: () => showGoalSelectorSheet(context),
            onShowCalculation: () {
              if (estimate != null) {
                showEnergyCalculationSheet(context, estimate);
              }
            },
            onCreateProfile: () => _openScreen(context, const ProfileScreen()),
          ),
          const SizedBox(height: 16),
          RecentActivitiesCard(
            now: provider.now,
            recentActivities: provider.recentActivities,
            runningSessions: provider.runningSessions,
            workoutSessions: provider.workoutSessions,
            onStartRunning: () => _goToRunning(context),
            onStartWorkout: () => _goToWorkout(context),
            onDeleteRunning: provider.deleteRunningSession,
            onDeleteWorkout: provider.deleteWorkoutSession,
          ),
          const SizedBox(height: 14),
          SecondaryButton(
            key: const Key('dashboard_open_analytics_button'),
            label: 'Lihat Grafik & Analitik Progres',
            icon: Icons.insights_rounded,
            fullWidth: true,
            onPressed: () => _openScreen(context, const AnalyticsScreen()),
          ),
        ],
      ),
    );
  }
}
