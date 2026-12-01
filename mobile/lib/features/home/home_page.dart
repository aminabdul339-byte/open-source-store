import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import 'widgets/category_grid.dart';
import 'widgets/home_header.dart';
import 'widgets/promo_banners.dart';
import 'widgets/service_section.dart';

/// Home tab: a fixed header (logo, language & currency, bell, search,
/// "Shop from") over a scrolling page of promotion banners, the category grid
/// and "Our Service". Follows the website's mobile home
/// (`src/app/(site)/(storefront)/page-client.tsx`).
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _headerKey = GlobalKey();
  double _headerHeight = 0;

  void _measureHeader() {
    final size = _headerKey.currentContext?.size;
    if (size != null && size.height != _headerHeight && mounted) {
      setState(() => _headerHeight = size.height);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The header's height changes with text size and language, so measure it
    // after layout and pad the scrolling content by it.
    SchedulerBinding.instance.addPostFrameCallback((_) => _measureHeader());
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                16.w,
                _headerHeight + 12.w,
                16.w,
                24.w,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PromoBanners(),
                  SizedBox(height: 12.w),
                  const CategoryGrid(),
                  SizedBox(height: 12.w),
                  const ServiceSection(),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: KeyedSubtree(key: _headerKey, child: const HomeHeader()),
          ),
        ],
      ),
    );
  }
}
