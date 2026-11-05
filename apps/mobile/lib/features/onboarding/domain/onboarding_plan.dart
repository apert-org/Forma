/// Deterministic onboarding calculation; coefficients preserve the existing
/// product behavior. No storage, widget or network dependency.
class OnboardingPlan {
  const OnboardingPlan({
    required this.goal,
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.activity,
    required this.experience,
  });
  final String goal, gender, activity, experience;
  final int age, heightCm;
  final double weightKg;

  // Plan calculation using the Mifflin-St Jeor equation.
  int get targetKcal {
    final bmr = gender == 'male'
        ? (10 * weightKg + 6.25 * heightCm - 5 * age + 5)
        : (10 * weightKg + 6.25 * heightCm - 5 * age - 161);

    final multiplier = switch (activity) {
      'sedentary' => 1.2,
      'high' => 1.6,
      _ => 1.4,
    };
    final tdee = bmr * multiplier;

    return switch (goal) {
      'cut' => (tdee - 400).round().clamp(1200, 4500),
      'muscle' => (tdee + 300).round().clamp(1500, 5000),
      _ => tdee.round().clamp(1300, 4500),
    };
  }

  int get proteinG {
    final ratio = switch (goal) {
      'muscle' => 2.1,
      'cut' => 2.0,
      _ => 1.8,
    };
    return (weightKg * ratio).round().clamp(50, 300);
  }

  int get fatG {
    final ratio = switch (goal) {
      'cut' => 0.8,
      _ => 0.95,
    };
    return (weightKg * ratio).round().clamp(30, 160);
  }

  int get carbsG {
    final total = targetKcal;
    final carbKcal = total - (proteinG * 4 + fatG * 9);
    return (carbKcal / 4).round().clamp(60, 650);
  }

  double get waterL {
    final l = weightKg * 0.033;
    return (l * 10).round() / 10;
  }

  static int workoutsForExperience(String experience) => switch (experience) {
    'beginner' => 3,
    'advanced' => 5,
    _ => 4,
  };
  static List<int> daysForExperience(String experience) =>
      switch (workoutsForExperience(experience)) {
        3 => const [1, 3, 5],
        5 => const [1, 2, 3, 5, 6],
        _ => const [1, 2, 4, 5],
      };
  int get workoutsCount => workoutsForExperience(experience);
  List<int> get days => daysForExperience(experience);
}
