// Icons of the product module, copied from the canvas (ProductDetail2,
// SkuSheet). Strokes use `currentColor`-free explicit colours via [_tint].
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

String _svg(String body, {String extra = ''}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" $extra>'
    '$body</svg>';

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Back chevron, mirrored in RTL.
const backChevronSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#222222" stroke-width="2.3" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="m15 18-6-6 6-6"/></svg>';

final shareSvg = _svg(
  '<path d="M13.5 4.5 20 10.5l-6.5 6v-3.3c-4.6 0-7.6 1.4-9.5 4.8.6-5.4 3.5-9.4 9.5-10.1z"/>',
  extra:
      'fill="none" stroke="#222222" stroke-width="2.1" stroke-linecap="round" '
      'stroke-linejoin="round"',
);

const closeSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round">'
    '<path d="M6 6l12 12M18 6 6 18"/></svg>';

String closeGraySvg(Color color) => _svg(
  '<path d="M6 6l12 12M18 6 6 18"/>',
  extra:
      'fill="none" stroke="${_hex(color)}" stroke-width="2.2" '
      'stroke-linecap="round"',
);

final playSvg = _svg(
  '<path d="M8 5.5v13a1 1 0 0 0 1.5.9l10.2-6.5a1 1 0 0 0 0-1.7L9.5 4.6A1 1 0 0 0 8 5.5z" fill="#FFFFFF"/>',
);

final playSmallSvg = _svg('<path d="M7 4.5v15l12-7.5z" fill="#FFFFFF"/>');

String volumeSvg({required bool muted}) => _svg(
  '<path d="M4 9.5v5h3.5l5 4v-13l-5 4z" fill="#FFFFFF"/>'
  '${muted ? '<path d="m16 9.5 5 5M21 9.5l-5 5" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/>' : '<path d="M16 9a4 4 0 0 1 0 6M18.5 6.5a7.5 7.5 0 0 1 0 11" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/>'}',
);

String heartSvg({required bool filled}) => _svg(
  '<path d="M12 20.5s-8.5-5-8.5-11A4.8 4.8 0 0 1 12 6.6a4.8 4.8 0 0 1 8.5 2.9c0 6-8.5 11-8.5 11z" '
  'fill="${filled ? '#EF4444' : 'none'}" '
  'stroke="${filled ? '#EF4444' : '#4B5563'}" stroke-width="1.8"/>',
);

final cartBagSvg = _svg(
  '<path d="M8.4 8.2V6.6a3.6 3.6 0 0 1 7.2 0v1.6" fill="none" stroke="#4B5563" stroke-width="1.8" stroke-linecap="round"/>'
  '<path d="M5.3 7.5h13.4c.8 0 1.4.6 1.5 1.4l.9 10.3a2.2 2.2 0 0 1-2.2 2.4H5.1a2.2 2.2 0 0 1-2.2-2.4l.9-10.3c.1-.8.7-1.4 1.5-1.4z" fill="none" stroke="#4B5563" stroke-width="1.8" stroke-linejoin="round"/>',
);

final purchaseHoursSvg = _svg(
  '<path d="M8.6 8V6.8a3.4 3.4 0 0 1 6.8 0V8" fill="none" stroke="#C2410C" stroke-width="1.8" stroke-linecap="round"/>'
  '<path d="M4.9 7.4h14.2c.7 0 1.3.5 1.4 1.2l1 9.9a2 2 0 0 1-2 2.2H4.5a2 2 0 0 1-2-2.2l1-9.9c.1-.7.7-1.2 1.4-1.2z" fill="#FF8A3D"/>'
  '<circle cx="16.6" cy="16.6" r="5" fill="#FFFFFF"/><circle cx="16.6" cy="16.6" r="4" fill="#CF0C02"/>'
  '<path d="M16.6 14.5v2.3l1.5 1" fill="none" stroke="#FFFFFF" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/>',
);

final domesticTruckSvg = _svg(
  '<rect x="1.8" y="6" width="12.4" height="10" rx="2" fill="#CF0C02"/>'
  '<path d="M14.2 9h3.6c.5 0 1 .3 1.3.7l2.4 3.3c.2.3.3.6.3.9V15a1 1 0 0 1-1 1h-6.6z" fill="#FF8A3D"/>'
  '<path d="M16 10.4h1.6l1.3 1.9H16z" fill="#FFFFFF"/>'
  '<circle cx="6" cy="17" r="2.2" fill="#222222"/><circle cx="6" cy="17" r=".8" fill="#FFFFFF"/>'
  '<circle cx="17.4" cy="17" r="2.2" fill="#222222"/><circle cx="17.4" cy="17" r=".8" fill="#FFFFFF"/>'
  '<path d="M4.6 9.4h5M4.6 12h3" stroke="#FFFFFF" stroke-width="1.3" stroke-linecap="round"/>',
);

final internationalSvg = _svg(
  '<circle cx="11" cy="13" r="8.5" fill="#FFD9C2"/>'
  '<path d="M2.6 13h16.8M11 4.5c2.3 2.4 3.4 5.2 3.4 8.5s-1.1 6.1-3.4 8.5M11 4.5C8.7 6.9 7.6 9.7 7.6 13s1.1 6.1 3.4 8.5" fill="none" stroke="#FF8A3D" stroke-width="1.2"/>'
  '<path d="m13.2 6.2 7.6-3.4c.7-.3 1.4.4 1.1 1.1l-3.4 7.6-1.7-1.7-1.9 1.9.2 1.6-1 1-.9-2.1-2.1-.9 1-1 1.6.2 1.9-1.9z" fill="#CF0C02"/>',
);

final doubleChevronSvg = _svg(
  '<path d="m6 7 5 5-5 5M13 7l5 5-5 5"/>',
  extra:
      'fill="none" stroke="#8A8F98" stroke-width="2.4" stroke-linecap="round" '
      'stroke-linejoin="round"',
);

final chevronRightSvg = _svg(
  '<path d="m9 6 6 6-6 6"/>',
  extra:
      'fill="none" stroke="#333333" stroke-width="2.2" stroke-linecap="round"',
);

final chevronDownSvg = _svg(
  '<path d="m6 9 6 6 6-6"/>',
  extra:
      'fill="none" stroke="#8A8F98" stroke-width="2.2" stroke-linecap="round"',
);

final clipboardSvg = _svg(
  '<rect x="8" y="2.5" width="8" height="4" rx="1"/>'
  '<path d="M16 4.5h2a2 2 0 0 1 2 2v13a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-13a2 2 0 0 1 2-2h2M12 11h4M12 16h4M8 11h.01M8 16h.01"/>',
  extra:
      'fill="none" stroke="#6B7280" stroke-width="1.6" stroke-linecap="round" '
      'stroke-linejoin="round"',
);

final checkSvg = _svg(
  '<path d="m5 12 5 5 9-10"/>',
  extra:
      'fill="none" stroke="#FFFFFF" stroke-width="3.6" stroke-linecap="round" '
      'stroke-linejoin="round"',
);

final whatsAppSvg = _svg(
  '<path d="M12 3.5a8.5 8.5 0 0 0-7.3 12.8L3.5 20.5l4.3-1.1A8.5 8.5 0 1 0 12 3.5z" fill="none" stroke="#FFFFFF" stroke-width="1.7" stroke-linejoin="round"/>'
  '<path d="M9.2 8.2c.2-.4.5-.4.7-.4h.5c.2 0 .4.1.5.4l.7 1.6c.1.2 0 .5-.1.6l-.5.6c-.1.1-.2.3 0 .5.4.7 1.4 1.9 2.7 2.4.2.1.4 0 .5-.1l.6-.7c.2-.2.4-.2.6-.1l1.6.8c.2.1.3.3.3.5 0 .5-.2 1.3-1 1.7-.7.4-1.8.4-3.4-.3-1.8-.8-3.3-2.5-3.8-3.4-.6-1-.8-2.5-.3-3.4z" fill="#FFFFFF"/>',
);

final xSvg = _svg(
  '<path d="M17.8 3h3.1l-6.8 7.8 8 10.2h-6.3l-4.9-6.4L5.3 21H2.2l7.3-8.3L1.8 3h6.4l4.4 5.8zm-1.1 16.2h1.7L7.4 4.7H5.6z" fill="#FFFFFF"/>',
);

final facebookSvg = _svg(
  '<path d="M13.5 21v-7.5h2.5l.4-3h-2.9V8.6c0-.9.3-1.5 1.5-1.5h1.5V4.4c-.3 0-1.2-.1-2.2-.1-2.2 0-3.7 1.3-3.7 3.8v2.4H8v3h2.6V21z" fill="#FFFFFF"/>',
);

final telegramSvg = _svg(
  '<path d="M4.2 11.4 18.6 5.8c.7-.3 1.3.2 1.1.9l-2.5 11.6c-.2.8-.7 1-1.3.6l-3.6-2.7-1.7 1.7c-.2.2-.4.3-.7.3l.3-3.7 6.8-6.1c.3-.3-.1-.4-.5-.2l-8.4 5.3-3.6-1.1c-.8-.3-.8-.8.2-1.1z" fill="#FFFFFF"/>',
);

final copyLinkSvg = _svg(
  '<path d="M10 14a4.5 4.5 0 0 0 6.4 0l3-3a4.5 4.5 0 0 0-6.4-6.4l-1 1"/>'
  '<path d="M14 10a4.5 4.5 0 0 0-6.4 0l-3 3a4.5 4.5 0 0 0 6.4 6.4l1-1"/>',
  extra: 'fill="none" stroke="#333333" stroke-width="2" stroke-linecap="round"',
);

final moreDotsSvg = _svg(
  '<circle cx="5.5" cy="12" r="1.9" fill="#333333"/>'
  '<circle cx="12" cy="12" r="1.9" fill="#333333"/>'
  '<circle cx="18.5" cy="12" r="1.9" fill="#333333"/>',
);

final minusSvg = _svg(
  '<path d="M5 12h14"/>',
  extra:
      'fill="none" stroke="#999999" stroke-width="2.4" stroke-linecap="round"',
);

final plusSvg = _svg(
  '<path d="M12 5v14M5 12h14"/>',
  extra:
      'fill="none" stroke="#333333" stroke-width="2.4" stroke-linecap="round"',
);

/// An icon from one of the strings above at [size] logical pixels.
Widget svgIcon(
  String svg, {
  required double size,
  bool matchTextDirection = false,
  Color? color,
}) => SvgPicture.string(
  svg,
  width: size,
  height: size,
  matchTextDirection: matchTextDirection,
  colorFilter: color == null ? null : ColorFilter.mode(color, BlendMode.srcIn),
);
