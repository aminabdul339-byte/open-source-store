import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../data/search_query.dart';

/// 1688 / Taobao / Weidian tabs (canvas: 46 high, 20px icons, 3px red
/// underline on the selected one).
class SearchSourceTabs extends StatelessWidget {
  const SearchSourceTabs({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final SearchChannel selected;
  final ValueChanged<SearchChannel> onSelect;

  static String _icon(SearchChannel channel, bool active) =>
      'assets/platforms/tab_${channel.apiValue}${active ? '_active' : ''}.png';

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.ruleSubtle)),
      ),
      child: Row(
        children: [
          for (final channel in SearchChannel.values)
            Expanded(
              child: _Tab(
                channel: channel,
                active: channel == selected,
                onTap: () => onSelect(channel),
              ),
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.channel,
    required this.active,
    required this.onTap,
  });

  final SearchChannel channel;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: channel.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Align(
          heightFactor: 1,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.w),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  height: 46,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        SearchSourceTabs._icon(channel, active),
                        width: 20.w,
                        height: 20.w,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          channel.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: active
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: active ? AppColors.primary : AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (active)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -1,
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
