import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:visualcheckup/core/ads/ad_ids.dart';
import 'package:visualcheckup/core/ads/mobile_ad_widgets.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/theme/app_theme.dart';
import 'package:visualcheckup/features/admin/data/admin_repository.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';

/// Hidden dynamic card slot on HomeScreen that remains invisible
/// (`SizedBox.shrink()`) until active items exist for [placement].
///
/// Multiple items assigned to the same [placement] are presented inside a single
/// card as horizontally swipeable slides supporting Image, HTML, and YouTube.
class DynamicPromoSlotCard extends StatefulWidget {
  const DynamicPromoSlotCard({
    super.key,
    required this.placement,
    this.repository,
    this.subscriptionRepository,
    this.margin = const EdgeInsets.only(bottom: 14),
    this.height = 228,
  });

  final PromotionPlacement placement;
  final AdminRepository? repository;
  final SubscriptionRepository? subscriptionRepository;
  final EdgeInsetsGeometry margin;
  final double height;

  @override
  State<DynamicPromoSlotCard> createState() => _DynamicPromoSlotCardState();
}

class _DynamicPromoSlotCardState extends State<DynamicPromoSlotCard> {
  final PageController _pageController = PageController();
  List<HealthPromotion> _items = const [];
  int _currentIndex = 0;
  bool _isAdminPreview = false;

  @override
  void initState() {
    super.initState();
    AdminRepository.promotionsRevisionNotifier.addListener(_load);
    AdPreviewController.instance.enabledNotifier.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AdminRepository.promotionsRevisionNotifier.removeListener(_load);
    AdPreviewController.instance.enabledNotifier.removeListener(_load);
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await AdPreviewController.instance.ensureLoaded();
    final subRepo = widget.subscriptionRepository ?? SubscriptionRepository();
    final sub = await subRepo.loadSubscription();
    final isAdminSession = sub.storeSource == 'admin';
    final adminPreview = isAdminSession && AdPreviewController.instance.isEnabled;
    final repo = widget.repository ?? AdminRepository();
    final all = await repo.loadPromotions(
      activeOnly: true,
      placement: widget.placement,
    );
    final filtered = all
        .where(
          (p) => !sub.isPro || adminPreview || p.showForProUsers,
        )
        .toList();
    if (!mounted) return;
    setState(() {
      _items = filtered;
      _isAdminPreview = adminPreview;
      if (_currentIndex >= _items.length) {
        _currentIndex = 0;
      }
    });
  }

  void _animateToPage(int index) {
    if (!_pageController.hasClients || index < 0 || index >= _items.length) {
      return;
    }
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  bool _isStandaloneNetworkAd(HealthPromotion p) {
    if (p.format == PromotionFormat.adMobBanner ||
        p.format == PromotionFormat.adMobMrec ||
        p.format == PromotionFormat.adMobNative) {
      return true;
    }
    if (p.format == PromotionFormat.adSense) {
      final isIos = !kIsWeb && Platform.isIOS;
      return p.effectiveAdUnitId(isIos: isIos).isNotEmpty;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      return const SizedBox.shrink();
    }

    final placementLabel = widget.placement.localizedLabel(context.l10n);
    if (_items.length == 1 && _isStandaloneNetworkAd(_items.first)) {
      return Padding(
        key: Key('dynamic_slot_card_${widget.placement.name}'),
        padding: widget.margin,
        child: _DynamicPromoSlide(
          promo: _items.first,
          index: 0,
          total: 1,
          isAdminPreview: _isAdminPreview,
          placementLabel: placementLabel,
        ),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final total = _items.length;

    return Container(
      key: Key('dynamic_slot_card_${widget.placement.name}'),
      margin: widget.margin,
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF162424) : Colors.white)
            .withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppTheme.primaryTeal.withValues(alpha: isDark ? 0.35 : 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: widget.height,
            child: Stack(
              children: [
                PageView.builder(
                  key: Key('dynamic_slot_pageview_${widget.placement.name}'),
                  controller: _pageController,
                  itemCount: total,
                  onPageChanged: (idx) {
                    if (mounted) setState(() => _currentIndex = idx);
                  },
                  itemBuilder: (context, idx) => _DynamicPromoSlide(
                    promo: _items[idx],
                    index: idx,
                    total: total,
                    isAdminPreview: _isAdminPreview,
                    placementLabel: placementLabel,
                  ),
                ),
                if (total > 1)
                  PositionedDirectional(
                    top: 10,
                    end: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.58),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${_currentIndex + 1} / $total',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (total > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    onPressed: _currentIndex > 0
                        ? () => _animateToPage(_currentIndex - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 20),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < total; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _currentIndex == i ? 18 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _currentIndex == i
                                ? AppTheme.primaryTeal
                                : colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ],
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    onPressed: _currentIndex < total - 1
                        ? () => _animateToPage(_currentIndex + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded, size: 20),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DynamicPromoSlide extends StatelessWidget {
  const _DynamicPromoSlide({
    required this.promo,
    required this.index,
    required this.total,
    this.isAdminPreview = false,
    this.placementLabel,
  });

  final HealthPromotion promo;
  final int index;
  final int total;
  final bool isAdminPreview;
  final String? placementLabel;

  PromotionFormat get _effectiveFormat {
    if (promo.format == PromotionFormat.youtube ||
        promo.youtubeVideoId != null) {
      return PromotionFormat.youtube;
    }
    if (promo.format == PromotionFormat.html ||
        promo.htmlContent.trim().isNotEmpty) {
      return PromotionFormat.html;
    }
    return promo.format;
  }

  Future<void> _launchExternal(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Ignore launcher failures on headless/test hosts.
    }
  }

  void _openHtmlReaderSheet(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (promo.title.trim().isNotEmpty) ...[
                Text(
                  promo.title.trim(),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SimpleHtmlContentView(
                html: promo.htmlContent,
                onTapLink: _launchExternal,
              ),
              if (promo.linkUrl.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    _launchExternal(promo.linkUrl);
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(
                    context.l10n.localeName == 'tr'
                        ? 'Bağlantıyı Aç'
                        : 'Open Link',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final format = _effectiveFormat;
    if (format == PromotionFormat.adMobBanner) {
      final isIos = !kIsWeb && Platform.isIOS;
      final unit = promo.effectiveAdUnitId(isIos: isIos);
      return Center(
        child: AdMobBannerWidget(
          adUnitId: AdIds.resolveBannerUnitId(unit),
          size: AdSize.banner,
          showDebugStatus: isAdminPreview,
          placementLabel: placementLabel,
        ),
      );
    }
    if (format == PromotionFormat.adMobMrec ||
        format == PromotionFormat.adMobNative) {
      final isIos = !kIsWeb && Platform.isIOS;
      final unit = promo.effectiveAdUnitId(isIos: isIos);
      return Center(
        child: AdMobBannerWidget(
          adUnitId: AdIds.resolveMrecOrNativeUnitId(unit),
          size: AdSize.mediumRectangle,
          showDebugStatus: isAdminPreview,
          placementLabel: placementLabel,
        ),
      );
    }
    if (format == PromotionFormat.adSense) {
      final isIos = !kIsWeb && Platform.isIOS;
      final unit = promo.effectiveAdUnitId(isIos: isIos);
      if (unit.isNotEmpty) {
        return Center(
          child: AdMobBannerWidget(
            adUnitId: AdIds.resolveBannerUnitId(unit),
            size: AdSize.banner,
            showDebugStatus: isAdminPreview,
            placementLabel: placementLabel,
          ),
        );
      }
      return _buildImageOrBannerSlide(context);
    }
    if (format == PromotionFormat.youtube) {
      return _buildYoutubeSlide(context);
    }
    if (format == PromotionFormat.html) {
      return _buildHtmlSlide(context);
    }
    return _buildImageOrBannerSlide(context);
  }

  Widget _buildYoutubeSlide(BuildContext context) {
    final targetUrl = promo.youtubeUrl.trim().isNotEmpty
        ? promo.youtubeUrl.trim()
        : promo.linkUrl.trim();
    final thumbUrl = (promo.imageUrl != null && promo.imageUrl!.trim().isNotEmpty)
        ? promo.imageUrl!.trim()
        : promo.youtubeThumbnailUrl;

    return InkWell(
      key: Key('dynamic_slide_youtube_${promo.id}'),
      onTap: targetUrl.isNotEmpty ? () => _launchExternal(targetUrl) : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (thumbUrl != null)
            Image.network(
              thumbUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallbackMediaBg(),
            )
          else
            _fallbackMediaBg(),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.12),
                  Colors.black.withValues(alpha: 0.78),
                ],
              ),
            ),
          ),
          Center(
            child: Container(
              width: 58,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
          PositionedDirectional(
            start: 14,
            end: 14,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (promo.title.trim().isNotEmpty)
                  Text(
                    promo.title.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (promo.subtitle.trim().isNotEmpty)
                  Text(
                    promo.subtitle.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHtmlSlide(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return InkWell(
      key: Key('dynamic_slide_html_${promo.id}'),
      onTap: () => _openHtmlReaderSheet(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (promo.title.trim().isNotEmpty) ...[
              Padding(
                padding: EdgeInsetsDirectional.only(end: total > 1 ? 48 : 0),
                child: Text(
                  promo.title.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryTeal,
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
            Expanded(
              child: ClipRect(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: SimpleHtmlContentView(
                    html: promo.htmlContent,
                    onTapLink: _launchExternal,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.article_outlined,
                  size: 14,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 5),
                Text(
                  context.l10n.localeName == 'tr'
                      ? 'Tamamını Görüntüle'
                      : 'Read Full',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (promo.linkUrl.trim().isNotEmpty) ...[
                  const Spacer(),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 15,
                    color: colorScheme.primary,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageOrBannerSlide(BuildContext context) {
    final hasImage =
        promo.imageUrl != null && promo.imageUrl!.trim().isNotEmpty;
    final hasLink = promo.linkUrl.trim().isNotEmpty;

    return InkWell(
      key: Key('dynamic_slide_image_${promo.id}'),
      onTap: hasLink ? () => _launchExternal(promo.linkUrl) : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            Image.network(
              promo.imageUrl!.trim(),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallbackMediaBg(),
            )
          else
            _fallbackMediaBg(),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: hasImage
                    ? [
                        Colors.black.withValues(alpha: 0.05),
                        Colors.black.withValues(alpha: 0.72),
                      ]
                    : [
                        AppTheme.primaryTeal.withValues(alpha: 0.85),
                        const Color(0xFF0B3B3C),
                      ],
              ),
            ),
          ),
          PositionedDirectional(
            start: 16,
            end: 16,
            bottom: 14,
            top: hasImage ? null : 16,
            child: Column(
              mainAxisAlignment:
                  hasImage ? MainAxisAlignment.end : MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (promo.title.trim().isNotEmpty)
                  Text(
                    promo.title.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                if (promo.subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    promo.subtitle.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
                if (hasLink) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.open_in_new_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.l10n.localeName == 'tr'
                            ? 'Detayları İncele'
                            : 'View Details',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.95),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackMediaBg() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D7676), Color(0xFF0A3D3E)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.local_hospital_outlined,
          size: 46,
          color: Colors.white.withValues(alpha: 0.25),
        ),
      ),
    );
  }
}

/// Safe, zero-dependency HTML renderer supporting headings (`h1`-`h3`),
/// paragraphs, line breaks, bold/italic spans, unordered lists, `<a href>` links,
/// and inline `<img src>` tags while stripping `<script>`/`<style>` blocks.
class SimpleHtmlContentView extends StatelessWidget {
  const SimpleHtmlContentView({
    super.key,
    required this.html,
    this.onTapLink,
  });

  final String html;
  final void Function(String url)? onTapLink;

  static final RegExp _unsafeTags = RegExp(
    r'<(script|style|iframe|object|embed)\b[^>]*>[\s\S]*?</\1>',
    caseSensitive: false,
  );
  static final RegExp _imgRegex = RegExp(
    "<img\\b[^>]*src=[\"']([^\"']+)[\"'][^>]*>",
    caseSensitive: false,
  );
  static final RegExp _blockRegex = RegExp(
    r'<(h[1-3]|p|li|div)\b[^>]*>([\s\S]*?)</\1>',
    caseSensitive: false,
  );
  static final RegExp _inlineTokenRegex = RegExp(
    r'''(<br\s*/?>|</?(?:b|strong|i|em)>|<a\b[^>]*href=["']([^"']+)["'][^>]*>|</a>|<[^>]+>)''',
    caseSensitive: false,
  );

  static String sanitizeAndDecodeText(String input) {
    final noScripts = input.replaceAll(_unsafeTags, '');
    return noScripts
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
  }

  @override
  Widget build(BuildContext context) {
    final cleaned = html.replaceAll(_unsafeTags, '').trim();
    if (cleaned.isEmpty) return const SizedBox.shrink();

    final children = <Widget>[];
    final matches = _blockRegex.allMatches(cleaned).toList();

    if (matches.isEmpty) {
      children.addAll(_buildSegmentWidgets(context, 'p', cleaned));
    } else {
      var cursor = 0;
      for (final m in matches) {
        if (m.start > cursor) {
          final leftover = cleaned.substring(cursor, m.start).trim();
          if (leftover.isNotEmpty) {
            children.addAll(_buildSegmentWidgets(context, 'p', leftover));
          }
        }
        final tag = (m.group(1) ?? 'p').toLowerCase();
        final inner = m.group(2) ?? '';
        children.addAll(_buildSegmentWidgets(context, tag, inner));
        cursor = m.end;
      }
      if (cursor < cleaned.length) {
        final tail = cleaned.substring(cursor).trim();
        if (tail.isNotEmpty) {
          children.addAll(_buildSegmentWidgets(context, 'p', tail));
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  List<Widget> _buildSegmentWidgets(
    BuildContext context,
    String tag,
    String rawInner,
  ) {
    final result = <Widget>[];
    final theme = Theme.of(context);
    final baseStyle = (tag == 'h1'
            ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)
            : tag == 'h2' || tag == 'h3'
                ? theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  )
                : theme.textTheme.bodyMedium?.copyWith(height: 1.4)) ??
        const TextStyle(fontSize: 13.5, height: 1.4);

    for (final img in _imgRegex.allMatches(rawInner)) {
      final src = img.group(1)?.trim() ?? '';
      if (src.isNotEmpty) {
        result.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                src,
                height: 110,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        );
      }
    }

    final withoutImgs = rawInner.replaceAll(_imgRegex, '');
    final spans = _parseInlineSpans(context, withoutImgs, baseStyle);
    if (spans.isNotEmpty) {
      final rich = Text.rich(TextSpan(children: spans, style: baseStyle));
      result.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: tag == 'li'
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• ', style: baseStyle),
                    Expanded(child: rich),
                  ],
                )
              : rich,
        ),
      );
    }
    return result;
  }

  List<InlineSpan> _parseInlineSpans(
    BuildContext context,
    String raw,
    TextStyle baseStyle,
  ) {
    final spans = <InlineSpan>[];
    var boldDepth = 0;
    var italicDepth = 0;
    String? activeHref;

    TextStyle currentStyle() {
      var s = baseStyle;
      if (boldDepth > 0) {
        s = s.copyWith(fontWeight: FontWeight.w800);
      }
      if (italicDepth > 0) {
        s = s.copyWith(fontStyle: FontStyle.italic);
      }
      if (activeHref != null) {
        s = s.copyWith(
          color: Theme.of(context).colorScheme.primary,
          decoration: TextDecoration.underline,
        );
      }
      return s;
    }

    void addText(String chunk) {
      final decoded = sanitizeAndDecodeText(chunk);
      if (decoded.isEmpty) return;
      final href = activeHref;
      if (href != null && onTapLink != null) {
        spans.add(
          TextSpan(
            text: decoded,
            style: currentStyle(),
            recognizer: TapGestureRecognizer()..onTap = () => onTapLink!(href),
          ),
        );
      } else {
        spans.add(TextSpan(text: decoded, style: currentStyle()));
      }
    }

    var cursor = 0;
    for (final m in _inlineTokenRegex.allMatches(raw)) {
      if (m.start > cursor) {
        addText(raw.substring(cursor, m.start));
      }
      final token = (m.group(1) ?? '').toLowerCase();
      if (token.startsWith('<br')) {
        spans.add(const TextSpan(text: '\n'));
      } else if (token == '<b>' || token == '<strong>') {
        boldDepth++;
      } else if (token == '</b>' || token == '</strong>') {
        if (boldDepth > 0) boldDepth--;
      } else if (token == '<i>' || token == '<em>') {
        italicDepth++;
      } else if (token == '</i>' || token == '</em>') {
        if (italicDepth > 0) italicDepth--;
      } else if (token.startsWith('<a')) {
        activeHref = m.group(2);
      } else if (token == '</a>') {
        activeHref = null;
      }
      cursor = m.end;
    }
    if (cursor < raw.length) {
      addText(raw.substring(cursor));
    }
    return spans;
  }
}
