import 'package:flutter/material.dart';

import '../../app/theme/theme_context.dart';

/// Status satu langkah pada [AppOrderStatusTimeline].
enum AppOrderTimelineStepState { done, active, upcoming }

/// Satu langkah timeline: label, ikon, state, dan waktu opsional.
@immutable
class AppOrderTimelineStep {
  const AppOrderTimelineStep({
    required this.label,
    required this.icon,
    required this.state,
    this.timeLabel,
  });

  final String label;
  final IconData icon;
  final AppOrderTimelineStepState state;

  /// Waktu update status; biasanya hanya diisi untuk langkah aktif.
  final String? timeLabel;
}

/// Timeline status pesanan yang data-driven.
///
/// Horizontal pada lebar dan text scale normal; berubah vertikal saat layar
/// sempit (<360 dp) atau text scale >1.3 agar label tidak bertabrakan. State
/// langkah dibacakan lewat `Semantics`, bukan hanya warna.
class AppOrderStatusTimeline extends StatelessWidget {
  const AppOrderStatusTimeline({super.key, required this.steps});

  final List<AppOrderTimelineStep> steps;

  static const _markerSlot = 28.0;
  static const _markerSize = 28.0;
  static const _markerSizeCompact = 22.0;
  static const _lineThickness = 2.0;

  bool _isVertical(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return width < 360 || textScale > 1.3;
  }

  Color _lineColor(ColorScheme scheme, AppOrderTimelineStepState state) {
    return state == AppOrderTimelineStepState.done
        ? scheme.primary
        : scheme.outlineVariant;
  }

  double _markerSizeFor(AppOrderTimelineStepState state) {
    return state == AppOrderTimelineStepState.active
        ? _markerSize
        : _markerSizeCompact;
  }

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;

    if (_isVertical(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < steps.length; index++)
            _VerticalStep(
              step: steps[index],
              isLast: index == steps.length - 1,
              markerSize: _markerSizeFor(steps[index].state),
              connectorColor: _lineColor(scheme, steps[index].state),
            ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < steps.length; index++)
          Expanded(
            child: _HorizontalStep(
              step: steps[index],
              markerSize: _markerSizeFor(steps[index].state),
              showLeftLine: index > 0,
              showRightLine: index < steps.length - 1,
              leftColor: index > 0
                  ? _lineColor(scheme, steps[index - 1].state)
                  : null,
              rightColor: index < steps.length - 1
                  ? _lineColor(scheme, steps[index].state)
                  : null,
            ),
          ),
      ],
    );
  }
}

class _HorizontalStep extends StatelessWidget {
  const _HorizontalStep({
    required this.step,
    required this.markerSize,
    required this.showLeftLine,
    required this.showRightLine,
    required this.leftColor,
    required this.rightColor,
  });

  final AppOrderTimelineStep step;
  final double markerSize;
  final bool showLeftLine;
  final bool showRightLine;
  final Color? leftColor;
  final Color? rightColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Semantics(
      container: true,
      label: _semanticsLabel(step),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: AppOrderStatusTimeline._markerSlot,
            child: Row(
              children: [
                Expanded(
                  child: showLeftLine && leftColor != null
                      ? _HorizontalLine(color: leftColor!)
                      : const SizedBox.shrink(),
                ),
                _StepMarker(step: step, size: markerSize),
                Expanded(
                  child: showRightLine && rightColor != null
                      ? _HorizontalLine(color: rightColor!)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.sm),
          Text(
            step.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: _labelWeight(step.state),
              color: _labelColor(step.state, scheme),
            ),
          ),
          if (step.timeLabel != null)
            Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text(
                step.timeLabel!,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: _timeColor(step.state, scheme),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VerticalStep extends StatelessWidget {
  const _VerticalStep({
    required this.step,
    required this.isLast,
    required this.markerSize,
    required this.connectorColor,
  });

  final AppOrderTimelineStep step;
  final bool isLast;
  final double markerSize;
  final Color connectorColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Semantics(
      container: true,
      label: _semanticsLabel(step),
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: AppOrderStatusTimeline._markerSlot,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  if (!isLast)
                    Positioned(
                      top: markerSize,
                      bottom: 0,
                      child: SizedBox(
                        width: AppOrderStatusTimeline._lineThickness,
                        child: ColoredBox(color: connectorColor),
                      ),
                    ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: _StepMarker(step: step, size: markerSize),
                  ),
                ],
              ),
            ),
            SizedBox(width: spacing.md),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  top: (AppOrderStatusTimeline._markerSlot - markerSize) / 2,
                  bottom: isLast ? 0 : spacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: _labelWeight(step.state),
                        color: _labelColor(step.state, scheme),
                      ),
                    ),
                    if (step.timeLabel != null)
                      Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Text(
                          step.timeLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: _timeColor(step.state, scheme),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepMarker extends StatelessWidget {
  const _StepMarker({required this.step, required this.size});

  final AppOrderTimelineStep step;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (background, foreground, border) = switch (step.state) {
      AppOrderTimelineStepState.done => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        null,
      ),
      AppOrderTimelineStepState.active => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        Border.all(color: scheme.primaryFixed, width: 3),
      ),
      AppOrderTimelineStepState.upcoming => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Border.all(color: scheme.outlineVariant),
      ),
    };

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: border,
        ),
        child: Icon(step.icon, size: size * 0.55, color: foreground),
      ),
    );
  }
}

class _HorizontalLine extends StatelessWidget {
  const _HorizontalLine({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppOrderStatusTimeline._lineThickness,
      child: ColoredBox(color: color),
    );
  }
}

String _semanticsLabel(AppOrderTimelineStep step) {
  final stateLabel = switch (step.state) {
    AppOrderTimelineStepState.done => 'selesai',
    AppOrderTimelineStepState.active => 'sedang berlangsung',
    AppOrderTimelineStepState.upcoming => 'menunggu',
  };
  final timeLabel = step.timeLabel;
  return timeLabel == null
      ? '${step.label}, $stateLabel'
      : '${step.label}, $stateLabel, pukul $timeLabel';
}

Color _labelColor(AppOrderTimelineStepState state, ColorScheme scheme) {
  return switch (state) {
    AppOrderTimelineStepState.done => scheme.onSurface,
    AppOrderTimelineStepState.active => scheme.primary,
    AppOrderTimelineStepState.upcoming => scheme.onSurfaceVariant,
  };
}

FontWeight _labelWeight(AppOrderTimelineStepState state) {
  return state == AppOrderTimelineStepState.active
      ? FontWeight.w700
      : FontWeight.w600;
}

Color _timeColor(AppOrderTimelineStepState state, ColorScheme scheme) {
  return state == AppOrderTimelineStepState.active
      ? scheme.primary
      : scheme.onSurfaceVariant;
}
