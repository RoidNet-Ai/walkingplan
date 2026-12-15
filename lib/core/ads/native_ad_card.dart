import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'ad_config.dart';
import 'ads_init.dart';

/// A native ad inside the plan list, clearly labelled "Ad / إعلان".
/// Collapses to nothing until loaded, on failure, or for Pro users.
class NativeAdCard extends StatefulWidget {
  const NativeAdCard({super.key});

  @override
  State<NativeAdCard> createState() => _NativeAdCardState();
}

class _NativeAdCardState extends State<NativeAdCard> {
  NativeAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  Future<void> _load() async {
    if (_requested || !mounted || kIsWeb || AdsInit.pro) return;
    _requested = true;
    try {
      final ad = NativeAd(
        adUnitId: AdConfig.nativeUnitId,
        request: AdRequest(nonPersonalizedAds: AdConfig.nonPersonalized),
        nativeTemplateStyle: NativeTemplateStyle(
          templateType: TemplateType.small,
          mainBackgroundColor: Theme.of(context).cardTheme.color,
        ),
        listener: NativeAdListener(
          onAdLoaded: (_) {
            debugPrint('${AdsInit.logTag}: native loaded');
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint(
                '${AdsInit.logTag}: native ${error.code} ${error.message}');
            ad.dispose();
          },
        ),
      );
      _ad = ad;
      debugPrint('${AdsInit.logTag}: native requesting ${AdConfig.nativeUnitId}');
      await ad.load();
    } catch (e) {
      debugPrint('${AdsInit.logTag}: native load threw $e');
    }
  }

  @override
  void initState() {
    super.initState();
    AdsInit.whenReady().then((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null || AdsInit.pro) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                context.tr('adLabel'),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(height: 110, child: AdWidget(ad: ad)),
          ],
        ),
      ),
    );
  }
}
