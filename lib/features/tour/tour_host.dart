import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../l10n/app_localizations.dart';
import 'tour_controller.dart';
import 'tour_steps.dart';
import 'tour_targets.dart';

/// Draws the app tour over the whole app: the screen goes dark, the thing being explained stays
/// lit with a ring around it, and a card says what it does. On a "tap" step the lit area is open,
/// so the user taps the real button and the tour moves on by itself; everywhere else the screen
/// is blocked until Next. It switches tabs for the steps, so it needs the app's [router].
class TourHost extends ConsumerStatefulWidget {
  const TourHost({super.key, required this.router, required this.child});
  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<TourHost> createState() => _TourHostState();
}

class _TourHostState extends ConsumerState<TourHost> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _hostKey = GlobalKey();
  late final AnimationController _pulse;
  int? _index;
  Rect? _hole;
  bool _ready = false;
  int _token = 0; // a newer step makes older, still-waiting work give up

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulse.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // Rotation or a keyboard moved things: find the highlighted spot again.
    if (_index != null && mounted) _prepare(_index);
  }

  /// Gets the screen for step [index] ready (switching tab, waiting for the target to appear,
  /// scrolling it into view) and then shows the highlight and the card.
  Future<void> _prepare(int? index) async {
    final token = ++_token;
    // Keep the Journal on the tab this step needs (and let it go when the tour ends).
    ref.read(tourJournalTabProvider.notifier).want(index == null ? null : TourStepId.values[index].journalTab);
    if (index == null) {
      _pulse.stop();
      // Skipped while the form is open: close it rather than leave the user inside it.
      if (tourFormPaths.contains(widget.router.routeInformationProvider.value.uri.path)) _leaveStackedScreens();
      setState(() {
        _index = null;
        _hole = null;
        _ready = false;
      });
      return;
    }
    final step = TourStepId.values[index];
    setState(() {
      _index = index;
      _hole = null;
      _ready = false;
    });
    if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    // Go to the step's tab, and also leave any screen stacked over the tabs (the Getting started
    // checklist, say): the tab's path can already be right while that screen still covers it, and
    // then every highlight would point at widgets hidden underneath.
    final router = widget.router;
    String here() => router.routeInformationProvider.value.uri.path;
    if (tourFormPaths.contains(step.path)) {
      // A form is opened on top of the Journal (so Back and the later steps close it again),
      // unless the user's own tap on + already did.
      final open = here() == step.path ||
          router.state.uri.path == step.path ||
          (step.target != null && tourKey(step.target!).currentContext != null);
      if (!open) {
        _leaveStackedScreens();
        if (here() != '/trans') router.go('/trans');
        router.push(step.path);
      }
    } else if (here() != step.path || router.canPop()) {
      _leaveStackedScreens();
      if (here() != step.path) router.go(step.path);
    }

    Rect? hole;
    final target = step.target;
    if (target != null) {
      // The tab may take a frame or two to appear, and a screen sliding away (the new-transaction
      // form closing) can still be moving things: take the spot once it has held still for a frame.
      Rect? last;
      for (var i = 0; i < 40; i++) {
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || token != _token) return;
        hole = await _measure(target, token);
        if (token != _token) return;
        if (hole != null && hole == last) break;
        last = hole;
      }
    }
    if (!mounted || token != _token) return;
    setState(() {
      _hole = hole;
      _ready = true;
    });
  }

  /// Closes screens stacked over the tabs. Bounded, so a screen that refuses to close can never
  /// spin this loop forever.
  void _leaveStackedScreens() {
    for (var pops = 0; pops < 10 && widget.router.canPop(); pops++) {
      widget.router.pop();
    }
  }

  Future<Rect?> _measure(TourTarget target, int token) async {
    final ctx = tourKey(target).currentContext;
    if (ctx == null || !ctx.mounted) return null;
    if (Scrollable.maybeOf(ctx) != null) {
      await Scrollable.ensureVisible(ctx, alignment: 0.5, duration: Duration.zero);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || token != _token) return null;
    }
    final box = tourKey(target).currentContext?.findRenderObject();
    final host = _hostKey.currentContext?.findRenderObject();
    if (box is! RenderBox || host is! RenderBox || !box.attached || !box.hasSize || !host.hasSize) return null;
    return host.globalToLocal(box.localToGlobal(Offset.zero)) & box.size;
  }

  void _next() {
    final controller = ref.read(tourProvider.notifier);
    if (controller.isLast) {
      _finish();
    } else {
      controller.next();
    }
  }

  void _finish() {
    ref.read(tourProvider.notifier).stop();
    ref.putSetting(SettingKeys.tourDone, '1');
    widget.router.go('/trans');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int?>(tourProvider, (_, next) {
      if (next != _index) _prepare(next);
    });
    final l = AppLocalizations.of(context);
    return Stack(
      key: _hostKey,
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_index != null && l != null) Positioned.fill(child: _overlay(context, l)),
      ],
    );
  }

  Widget _overlay(BuildContext context, AppLocalizations l) {
    final scheme = Theme.of(context).colorScheme;
    final index = _index!;
    final step = TourStepId.values[index];
    final isLast = index == TourStepId.values.length - 1;

    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      final hole = _hole?.inflate(6).intersect(Offset.zero & size);
      final open = _ready && step.tap && hole != null && !hole.isEmpty; // the lit area can be tapped
      Widget block(Rect r) => r.width <= 0 || r.height <= 0
          ? const SizedBox.shrink()
          : Positioned.fromRect(rect: r, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}, child: const SizedBox.expand()));

      final card = _TourCard(
        key: const Key('tour-card'),
        title: tourTitle(l, step),
        body: tourBody(l, step),
        counter: l.tourStepOf(index + 1, TourStepId.values.length),
        tapHint: step.tap && hole != null ? l.tourTapHint : null,
        nextLabel: isLast ? l.tourFinish : l.tourNext,
        onNext: _next,
        onBack: index > 0 ? ref.read(tourProvider.notifier).back : null,
        onSkip: ref.read(tourProvider.notifier).stop,
        skipLabel: l.tourSkip,
        backLabel: l.tourBack,
      );

      Widget placed;
      if (hole == null) {
        placed = Align(alignment: Alignment.center, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: card));
      } else if (hole.center.dy > size.height / 2) {
        placed = Positioned(left: 16, right: 16, bottom: size.height - hole.top + 14, child: Center(child: card));
      } else {
        placed = Positioned(left: 16, right: 16, top: hole.bottom + 14, child: Center(child: card));
      }

      return Stack(children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => CustomPaint(painter: _ScrimPainter(hole: _ready ? hole : null, ring: scheme.primary, pulse: _pulse.value)),
            ),
          ),
        ),
        if (open) ...[
          block(Rect.fromLTRB(0, 0, size.width, hole.top)),
          block(Rect.fromLTRB(0, hole.bottom, size.width, size.height)),
          block(Rect.fromLTRB(0, hole.top, hole.left, hole.bottom)),
          block(Rect.fromLTRB(hole.right, hole.top, size.width, hole.bottom)),
          // Lets the tap through to the real button, and moves the tour on once it has happened.
          Positioned.fromRect(
            rect: hole,
            child: Listener(
              key: const Key('tour-tap-area'),
              behavior: HitTestBehavior.translucent,
              onPointerUp: (_) => scheduleMicrotask(() {
                if (mounted && _index == index) _next();
              }),
            ),
          ),
        ] else
          block(Offset.zero & size),
        if (_ready) placed,
      ]);
    });
  }
}

class _TourCard extends StatelessWidget {
  const _TourCard({
    super.key,
    required this.title,
    required this.body,
    required this.counter,
    required this.nextLabel,
    required this.onNext,
    required this.onSkip,
    required this.skipLabel,
    required this.backLabel,
    this.onBack,
    this.tapHint,
  });
  final String title, body, counter, nextLabel, skipLabel, backLabel;
  final String? tapHint;
  final VoidCallback onNext, onSkip;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Material(
        elevation: 12,
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(counter, style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 4),
            Text(title, style: text.titleMedium),
            const SizedBox(height: 6),
            Text(body, style: text.bodyMedium),
            if (tapHint != null) ...[
              const SizedBox(height: 10),
              Row(children: [
                Icon(Icons.touch_app_outlined, size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Expanded(child: Text(tapHint!, style: text.bodySmall?.copyWith(color: scheme.primary))),
              ]),
            ],
            const SizedBox(height: 8),
            Row(children: [
              TextButton(onPressed: onSkip, child: Text(skipLabel)),
              const Spacer(),
              if (onBack != null) TextButton(onPressed: onBack, child: Text(backLabel)),
              const SizedBox(width: 4),
              FilledButton(onPressed: onNext, child: Text(nextLabel)),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Darkens everything except [hole], and rings it (the ring breathes with [pulse]).
class _ScrimPainter extends CustomPainter {
  _ScrimPainter({required this.hole, required this.ring, required this.pulse});
  final Rect? hole;
  final Color ring;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Path()..addRect(Offset.zero & size);
    final h = hole;
    final scrim = Paint()..color = Colors.black.withValues(alpha: 0.72);
    if (h == null) {
      canvas.drawPath(screen, scrim);
      return;
    }
    final shape = RRect.fromRectAndRadius(h, const Radius.circular(12));
    canvas.drawPath(Path.combine(PathOperation.difference, screen, Path()..addRRect(shape)), scrim);
    canvas.drawRRect(
      shape.inflate(2 + 4 * pulse),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = ring.withValues(alpha: 0.55 + 0.45 * (1 - pulse)),
    );
  }

  @override
  bool shouldRepaint(_ScrimPainter old) => old.hole != hole || old.pulse != pulse || old.ring != ring;
}
