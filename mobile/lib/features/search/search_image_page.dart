import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/app_spinner.dart';
import 'data/search_image.dart';

/// Image search entry (`/search/image`, the camera on every search bar): asks
/// for a photo (camera or gallery), compresses and uploads it, then replaces
/// itself with the results. Cancel, a denied camera or a failed upload return
/// to the previous screen with a toast.
class SearchImagePage extends ConsumerStatefulWidget {
  const SearchImagePage({super.key});

  @override
  ConsumerState<SearchImagePage> createState() => _SearchImagePageState();
}

class _SearchImagePageState extends ConsumerState<SearchImagePage> {
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_start()));
  }

  void _leave() {
    if (!mounted) return;
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/');
    }
  }

  Future<void> _start() async {
    if (!mounted) return;
    final source = await showAppBottomSheet<SearchImageSource>(
      context,
      builder: (_) => const _SourceSheet(),
    );
    if (source == null) return _leave();
    if (!mounted) return;
    setState(() => _uploading = true);
    final outcome = await ref.read(searchImageUploaderProvider).run(source);
    if (!mounted) return;
    final toaster = ref.read(toasterProvider);
    switch (outcome) {
      case SearchImageUploaded(:final id):
        SearchResultsRoute(img: id).pushReplacement(context);
      case SearchImageCancelled():
        _leave();
      case SearchImageDenied():
        toaster.error('Allow camera access in Settings to take a photo'.tr());
        _leave();
      case SearchImageFailed(:final failure):
        // A 401 has already signed the customer out; the sign-in gate takes
        // over, so no toast on top of it.
        if (failure is! UnauthorizedFailure) {
          toaster.error('Image upload failed, please try again'.tr());
        }
        _leave();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          const AppHeader(title: ''),
          Expanded(
            child: Center(
              child: _uploading
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppSpinner(size: 24),
                        SizedBox(height: 12.w),
                        Text(
                          'Uploading, please wait'.tr(),
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Camera or gallery. App-only (the canvas has no board for it; the website's
/// file input shows the system chooser).
class _SourceSheet extends StatelessWidget {
  const _SourceSheet();

  @override
  Widget build(BuildContext context) {
    Widget row(String label, IconData icon, SearchImageSource source) =>
        InkWell(
          onTap: () => Navigator.of(context).pop(source),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.w),
            child: Row(
              children: [
                Icon(icon, size: 22, color: AppColors.ink),
                SizedBox(width: 14.w),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row(
          'Take photo'.tr(),
          Icons.photo_camera_outlined,
          SearchImageSource.camera,
        ),
        row(
          'Choose from gallery'.tr(),
          Icons.photo_library_outlined,
          SearchImageSource.gallery,
        ),
      ],
    );
  }
}
