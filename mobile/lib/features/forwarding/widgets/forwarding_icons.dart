// Icons of the Forwarding canvases (Forwarding.dc.html, WarehouseParcel.dc.html),
// copied verbatim.

String _icon(
  String body,
  String stroke, {
  String width = '2',
  String fill = 'none',
}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="$fill" '
    'stroke="$stroke" stroke-width="$width" stroke-linecap="round" '
    'stroke-linejoin="round">$body</svg>';

const _copyBody =
    '<rect x="9" y="9" width="11" height="11" rx="2"/>'
    '<path d="M5 15V6a2 2 0 0 1 2-2h8"/>';

/// The copy icon in [color] (`#RRGGBB`).
String forwardingCopySvg(String color) => _icon(_copyBody, color);

/// The white check inside a selected round check circle.
final forwardingCheckSvg = _icon(
  '<path d="m5 12 5 5 9-10"/>',
  '#FFFFFF',
  width: '3.4',
);

final forwardingClockSvg = _icon(
  '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  '#2563EB',
);

final forwardingChevronDownSvg = _icon(
  '<path d="m6 9 6 6 6-6"/>',
  '#1677FF',
  width: '2.6',
);

/// The photo glyph on a photo tile, in white ([size] only for callers).
final forwardingImageSvg = _icon(
  '<rect x="3" y="5" width="18" height="14" rx="2.5"/>'
      '<circle cx="9" cy="10.5" r="1.6"/><path d="m4 17 5-4.5 4 3.5 3-2.5 4 3.5"/>',
  '#FFFFFF',
);

final forwardingTruckSvg = _icon(
  '<path d="M2 6.5h11v10H2zM13 10h4.5l3.5 3.5v3H13z"/>'
      '<circle cx="7" cy="17.5" r="1.8" fill="#FFFFFF"/>'
      '<circle cx="17" cy="17.5" r="1.8" fill="#FFFFFF"/>',
  '#FF6A00',
);

final forwardingArrowRightSvg = _icon(
  '<path d="M5 12h14M13 6l6 6-6 6"/>',
  '#FF6A00',
  width: '2.2',
);

final forwardingCloseSvg = _icon(
  '<path d="M6 6l12 12M18 6 6 18"/>',
  '#8A8F98',
  width: '2.4',
);
