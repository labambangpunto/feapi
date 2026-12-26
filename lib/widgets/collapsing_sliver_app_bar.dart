import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/app_typography.dart';

class CollapsingSliverAppBar extends StatelessWidget {
  const CollapsingSliverAppBar({
    super.key,
    required this.title,
    this.expandedTitle,
    this.subtitle,
    this.subtitleColor,
    this.expandedHeight = defaultExpandedHeight,
    this.toolbarHeight = defaultCollapsedHeight,
    this.leading,
    this.actions,
  });

  static const double defaultExpandedHeight = 152.0;
  static const double defaultCollapsedHeight = kToolbarHeight;

  final String title;
  final String? expandedTitle;
  final String? subtitle;
  final Color? subtitleColor;
  final double expandedHeight;
  final double toolbarHeight;
  final Widget? leading;
  final List<Widget>? actions;

  /// Animasi collapsing Large-to-Small hanya aktif pada platform mobile (Android/iOS).
  static bool isCollapsingEnabled(BuildContext context) {
    if (kIsWeb) return false;
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.android ||
        platform == TargetPlatform.iOS;
  }

  /// ScrollPhysics dengan efek magnet/snapping di rentang transisi Large -> Small.
  static const ScrollPhysics snapPhysics = CollapsingAppBarSnapScrollPhysics();

  /// Mengembalikan [snapPhysics] hanya pada platform mobile; `null` di desktop.
  static ScrollPhysics? physicsFor(BuildContext context) {
    return isCollapsingEnabled(context) ? snapPhysics : null;
  }

  /// Menghitung tinggi minimum konten di bawah SliverAppBar agar transisi
  /// penyusutan Large -> Small selalu dapat dicapai dengan mulus di mobile.
  /// Di desktop mengembalikan `0.0` karena AppBar tidak menyusut.
  static double minBodyHeightFor(
    BuildContext context, {
    required double viewportHeight,
    required EdgeInsets mediaPadding,
    double collapsedHeight = defaultCollapsedHeight,
  }) {
    if (!isCollapsingEnabled(context)) return 0.0;
    return (viewportHeight -
            mediaPadding.top -
            collapsedHeight -
            mediaPadding.bottom)
        .clamp(0.0, double.infinity);
  }

  double _collapseProgress(BuildContext context) {
    final settings = context
        .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    if (settings == null) return 0.0;
    final delta = settings.maxExtent - settings.minExtent;
    if (delta <= 0) return 1.0;
    return (1.0 - (settings.currentExtent - settings.minExtent) / delta).clamp(
      0.0,
      1.0,
    );
  }

  Widget _buildSmallTitleColumn({
    required Color subtitleColor,
    required bool hasSubtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.appBarHeadingStyle,
        ),
        if (hasSubtitle)
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: subtitleColor,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveSubtitleColor = subtitleColor ?? colorScheme.primary;
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;

    if (!isCollapsingEnabled(context)) {
      return SliverAppBar(
        pinned: true,
        toolbarHeight: toolbarHeight,
        leading: leading,
        actions: actions,
        title: _buildSmallTitleColumn(
          subtitleColor: effectiveSubtitleColor,
          hasSubtitle: hasSubtitle,
        ),
      );
    }

    return SliverAppBar(
      pinned: true,
      toolbarHeight: toolbarHeight,
      expandedHeight: expandedHeight,
      leading: leading,
      actions: actions,
      title: Builder(
        builder: (ctx) {
          final t = _collapseProgress(ctx);
          final opacity = Curves.easeOut.transform(
            ((t - 0.45) / 0.40).clamp(0.0, 1.0),
          );
          if (opacity <= 0.0) {
            return const SizedBox.shrink();
          }
          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(0, (1.0 - opacity) * 6.0),
              child: _buildSmallTitleColumn(
                subtitleColor: effectiveSubtitleColor,
                hasSubtitle: hasSubtitle,
              ),
            ),
          );
        },
      ),
      flexibleSpace: Builder(
        builder: (ctx) {
          final t = _collapseProgress(ctx);
          final opacity =
              1.0 - Curves.easeIn.transform((t / 0.60).clamp(0.0, 1.0));
          if (opacity <= 0.0) {
            return const SizedBox.shrink();
          }
          return IgnorePointer(
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.34,
              child: ClipRect(
                child: SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: AlignmentDirectional.bottomStart,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        0,
                        16,
                        16,
                      ),
                      child: Opacity(
                        opacity: opacity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                expandedTitle ?? title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                  fontVariations:
                                      AppTypography.appBarHeadingFontVariations,
                                ),
                              ),
                            ),
                            if (hasSubtitle)
                              Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: effectiveSubtitleColor,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class CollapsingAppBarSnapScrollPhysics extends ScrollPhysics {
  const CollapsingAppBarSnapScrollPhysics({
    this.snapExtent =
        CollapsingSliverAppBar.defaultExpandedHeight -
        CollapsingSliverAppBar.defaultCollapsedHeight,
    super.parent,
  });

  final double snapExtent;

  @override
  CollapsingAppBarSnapScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return CollapsingAppBarSnapScrollPhysics(
      snapExtent: snapExtent,
      parent: buildParent(ancestor),
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // Biarkan perilaku overscroll (misal BouncingScrollPhysics di iOS) berjalan normal
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }

    final effectiveSnapExtent = snapExtent.clamp(0.0, position.maxScrollExtent);
    if (effectiveSnapExtent <= 0.0) {
      return super.createBallisticSimulation(position, velocity);
    }

    final tolerance = toleranceFor(position);
    final parentSimulation = super.createBallisticSimulation(
      position,
      velocity,
    );

    final double projectedEnd;
    if (parentSimulation == null) {
      projectedEnd = position.pixels;
    } else {
      final candidateEnd = parentSimulation.x(10.0);
      projectedEnd = candidateEnd.isFinite ? candidateEnd : position.pixels;
    }

    // Jika simulasi normal berhenti di luar zona transisi (sudah sepenuhnya
    // expand di 0 atau sudah melewati batas collapse), gunakan simulasi normal.
    final isInSnapZone =
        projectedEnd > tolerance.distance &&
        projectedEnd < effectiveSnapExtent - tolerance.distance;
    if (!isInSnapZone) {
      return parentSimulation;
    }

    final double target;
    if (position.pixels < effectiveSnapExtent && velocity.abs() > 150.0) {
      target = velocity > 0 ? effectiveSnapExtent : 0.0;
    } else {
      target = projectedEnd >= (effectiveSnapExtent / 2.0)
          ? effectiveSnapExtent
          : 0.0;
    }

    if ((target - position.pixels).abs() <= tolerance.distance) {
      return null;
    }

    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }
}
