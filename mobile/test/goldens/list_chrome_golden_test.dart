import 'package:flutter/cupertino.dart' show RefreshIndicatorMode;
import 'package:flutter/material.dart';
import 'package:jiyun_app_client/shared/list/list_footer.dart';
import 'package:jiyun_app_client/shared/list/refresh_header.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';

import 'golden_support.dart';

Widget _refresh(RefreshIndicatorMode mode) => SizedBox(
  height: refreshHeaderExtent,
  child: RefreshHeader(mode: mode),
);

void main() {
  goldenSuite('list_chrome', [
    GoldenCase('footer loading', () => const ListFooter.loading()),
    GoldenCase('footer end', () => const ListFooter.end()),
    GoldenCase('footer error', () => ListFooter.error(onRetry: () {})),
    GoldenCase('error state', () => ErrorState(onRetry: () {})),
    GoldenCase('pull', () => _refresh(RefreshIndicatorMode.drag)),
    GoldenCase('release', () => _refresh(RefreshIndicatorMode.armed)),
    GoldenCase('refreshing', () => _refresh(RefreshIndicatorMode.refresh)),
  ]);
}
