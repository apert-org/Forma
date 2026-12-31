import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';
import 'package:forma/features/onboarding/presentation/onboarding_page.dart';
import 'package:forma/features/onboarding/presentation/profile_editor_page.dart';
import 'package:go_router/go_router.dart';

import '../../support/test_helpers.dart';
import 'profile_persistence_test.dart' show profilePayload;

class _Profile extends LocalProfileController {
  @override
  Future<LocalProfile> build() async =>
      const LocalProfile(id: localProfileId, displayName: 'Test');
}

void main() {
  setUpAll(loadFormaTestFonts);

  for (final dark in [true, false]) {
    for (final scene in [
      'welcome',
      'goal',
      'identity',
      'body',
      'activity',
      'result',
      'editor',
    ]) {
      testWidgets('$scene composition dark=$dark', (tester) async {
        await tester.binding.setSurfaceSize(const Size(393, 852));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final page = switch (scene) {
          'editor' => const ProfileEditorPage(),
          _ => OnboardingPage(
            initialStep: [
              'welcome',
              'goal',
              'identity',
              'body',
              'activity',
              'result',
            ].indexOf(scene),
          ),
        };
        final router = GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => page)],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              activeProfileProvider.overrideWith(_Profile.new),
              workoutSetupProvider.overrideWith(
                (ref) async =>
                    scene == 'editor' ? Map.of(profilePayload) : null,
              ),
            ],
            child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: dark ? FormaTheme.dark : FormaTheme.light,
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
