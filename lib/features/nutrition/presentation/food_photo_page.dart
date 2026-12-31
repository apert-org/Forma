import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/design_system.dart';
import '../../assistant/data/food_photo_input.dart';
import '../../assistant/domain/assistant.dart';
import '../../assistant/presentation/assistant_consent.dart';
import '../../assistant/presentation/assistant_glow.dart';
import '../application/food_photo_estimator.dart';
import '../domain/food_photo_estimate.dart';

class FoodPhotoDraft {
  const FoodPhotoDraft(this.photo, [this.estimate]);
  final AgentPhoto photo;
  final FoodPhotoEstimate? estimate;
}

/// The image and inference stay in memory until the product editor saves.
class FoodPhotoPage extends ConsumerStatefulWidget {
  const FoodPhotoPage({
    this.photo,
    this.recognize = false,
    this.startCamera = false,
    super.key,
  });
  final AgentPhoto? photo;
  final bool recognize, startCamera;
  @override
  ConsumerState<FoodPhotoPage> createState() => _FoodPhotoPageState();
}

class _FoodPhotoPageState extends ConsumerState<FoodPhotoPage> {
  late AgentPhoto? photo = widget.photo;
  bool picking = false,
      recognizing = false,
      needsAiSetup = false,
      _cancelled = false;
  String? error;
  bool get busy => picking || recognizing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.startCamera) {
        _pick(true);
      } else if (widget.recognize && photo != null) {
        _recognize();
      }
    });
  }

  @override
  void dispose() {
    _cancelled = true;
    super.dispose();
  }

  Future<void> _pick(bool camera) async {
    if (busy) return;
    setState(() {
      picking = true;
      error = null;
      _cancelled = false;
    });
    var selected = false;
    try {
      await ref.read(activeProfileProvider.future);
      final result = await ref
          .read(foodPhotoInputProvider)
          .pick(camera: camera);
      if (!mounted || _cancelled || result == null) return;
      setState(() => photo = result);
      selected = true;
    } catch (e) {
      if (mounted && !_cancelled) {
        setState(
          () => error = e is AgentFailure ? e.message : 'Could not open the photo. Check camera permission or pick an image from your gallery.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
    if (!mounted || _cancelled || !selected) return;
    if (widget.recognize) {
      await _recognize();
    } else {
      Navigator.of(context).pop(FoodPhotoDraft(photo!));
    }
  }

  Future<void> _recognize() async {
    if (busy || photo == null) return;
    setState(() {
      recognizing = true;
      needsAiSetup = false;
      _cancelled = false;
      error = null;
    });
    try {
      await ref.read(activeProfileProvider.future);
      if (!mounted ||
          _cancelled ||
          !await ensureAgentConsent(context, ref) ||
          !mounted ||
          _cancelled) {
        return;
      }
      final result = await ref
          .read(foodPhotoEstimatorProvider)
          .estimate(photo!, isCancelled: () => _cancelled || !mounted);
      if (mounted && !_cancelled) {
        Navigator.of(context).pop(FoodPhotoDraft(photo!, result));
      }
    } catch (e) {
      if (e is AgentFailure && e.code == 'cancelled') return;
      if (mounted && !_cancelled) {
        setState(() {
          needsAiSetup =
              e is AgentFailure &&
              (e.code == 'not_configured' || e.code == 'invalid_api_key');
          error = e is AgentFailure ? e.message : 'Could not recognize the food. Try again or fill it in manually.';
        });
      }
    } finally {
      if (mounted) setState(() => recognizing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    return FormaScaffold(
      title: widget.recognize ? 'Food from photo' : 'Food photo',
      bottomAction: recognizing
          ? FormaButton(
              label: 'Cancel recognition',
              secondary: true,
              onPressed: () {
                _cancelled = true;
                Navigator.of(context).pop();
              },
            )
          : photo == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (needsAiSetup) ...[
                  FormaButton(
                    key: const ValueKey('food-photo-open-ai-settings-btn'),
                    label: 'Open AI settings',
                    onPressed: () {
                      final router = GoRouter.maybeOf(context);
                      if (router == null) return;
                      router.push('/settings/ai').then((_) {
                        if (mounted) {
                          setState(() => needsAiSetup = false);
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                if (widget.recognize && !needsAiSetup) ...[
                  FormaButton(
                    label: error == null ? 'Recognize with AI' : 'Try again',
                    onPressed: busy ? null : _recognize,
                  ),
                  const SizedBox(height: 12),
                ],
                FormaButton(
                  label: widget.recognize ? 'Fill in manually' : 'Use photo',
                  secondary: widget.recognize && !needsAiSetup,
                  onPressed: busy
                      ? null
                      : () => Navigator.of(context).pop(FoodPhotoDraft(photo!)),
                ),
              ],
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          FormaTokens.screenPadding,
          16,
          FormaTokens.screenPadding,
          32,
        ),
        children: [
          if (error != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(error!, style: TextStyle(color: p.errorText)),
            ),
            const SizedBox(height: 20),
          ],
          if (photo != null) ...[
            AgentGlow(
              active: recognizing,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FormaTokens.rowRadius),
                  border: Border.all(color: p.hairline, width: 0.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(FormaTokens.rowRadius),
                  child: ColoredBox(
                    color: FormaTokens.mediaSurface,
                    child: Image.memory(
                      photo!.bytes,
                      height: recognizing || error != null ? 160 : 240,
                      width: double.infinity,
                      fit: BoxFit.contain,
                      semanticLabel: 'Selected food photo',
                      errorBuilder: (_, _, _) => SizedBox(
                        height: recognizing || error != null ? 160 : 240,
                        width: double.infinity,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
          ],
          if (busy) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                recognizing
                    ? 'Recognizing food…'
                    : 'Opening camera or gallery…',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: MediaQuery.disableAnimationsOf(context)
                  ? FormaIcon(FormaSymbol.hourglass, color: p.accentText)
                  : Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: p.tint,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Container(
                              width: 5,
                              height: 5,
                              margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
                              decoration: BoxDecoration(
                                color: p.accentText.withValues(
                                  alpha: 0.35 + i * 0.3,
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            Text(
              recognizing
                  ? 'Estimating the name and macros. You can edit the result.'
                  : 'Choose one photo.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: p.secondary),
            ),
          ] else ...[
            if (photo == null) ...[
              Text(
                'Take a photo of a dish or label',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                widget.recognize
                    ? 'AI will suggest a name and macros. You can review them before saving.'
                    : 'The photo will be attached to this food.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: p.secondary),
              ),
              const SizedBox(height: 28),
            ],
            FormaButton(
              label: photo == null ? 'Take photo' : 'Retake photo',
              leading: FormaIcon(
                FormaSymbol.camera,
                color: photo == null ? FormaTokens.onAccent : p.accentText,
              ),
              secondary: photo != null,
              onPressed: () => _pick(true),
            ),
            const SizedBox(height: 12),
            FormaButton(
              label: 'Choose from gallery',
              leading: const FormaIcon(FormaSymbol.photo),
              secondary: true,
              onPressed: () => _pick(false),
            ),
          ],
        ],
      ),
    );
  }
}
