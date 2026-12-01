// Icons of the NewShipment / ShipmentPay / ShipmentDetail canvases, copied
// verbatim (stroke colours are the canvas ones).

String _outline(String body, String color, {String width = '2'}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
    'fill="none" stroke="$color" stroke-width="$width" '
    'stroke-linecap="round" stroke-linejoin="round">$body</svg>';

const _pin =
    '<path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 0 1 16 0z"/>'
    '<circle cx="12" cy="10" r="3"/>';

final pinRedSvg = _outline(_pin, '#CF0C02');
final warningTriangleSvg = _outline(
  '<path d="M12 3 2 20h20z"/><path d="M12 10v4M12 17v.1"/>',
  '#9A5B00',
);

final closeSheetSvg = _outline(
  '<path d="M6 6l12 12M18 6 6 18"/>',
  '#8A8F98',
  width: '2.2',
);

final emptyAddressMapSvg = _outline(
  '<path d="M3 7.5 9 5l6 2.5L21 5v11.5L15 19l-6-2.5L3 19zM9 5v11.5M15 7.5V19" stroke="#D1D5DB"/>'
      '<path d="M16.5 3.5c-2 0-3.5 1.5-3.5 3.4 0 2.5 3.5 5.6 3.5 5.6S20 9.4 20 6.9c0-1.9-1.5-3.4-3.5-3.4z" fill="#FFFFFF"/>'
      '<circle cx="16.5" cy="6.9" r="1.2"/>',
  '#CF0C02',
  width: '1.6',
);

final routeClockSvg = _outline(
  '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  '#6B7078',
);

final routeAlertSvg = _outline(
  '<path d="M12 5v9M12 19v.5"/>',
  '#FFFFFF',
  width: '4',
);

const _pencil =
    '<path d="M12 20h9M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/>';
final pencilGraySvg = _outline(_pencil, '#9CA3AF');

const _copy =
    '<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15V6a2 2 0 0 1 2-2h8"/>';
final copyGraySvg = _outline(_copy, '#9CA3AF');
final copyMutedSvg = _outline(_copy, '#6B7078');

String plusSvg(String color) =>
    _outline('<path d="M12 5v14M5 12h14"/>', color, width: '2.4');

String chevronRightSvg(String color, {String width = '2'}) =>
    _outline('<path d="m9 6 6 6-6 6"/>', color, width: width);

String chevronDownSvg(String color, {String width = '2'}) =>
    _outline('<path d="m6 9 6 6 6-6"/>', color, width: width);

String chevronUpSvg(String color) =>
    _outline('<path d="m18 15-6-6-6 6"/>', color);

final unavailableTruckSvg = _outline(
  '<path d="M2 6.5h11v10H2zM13 10h4.5l3.5 3.5v3H13z"/>'
      '<circle cx="7" cy="17.5" r="1.8" fill="#FFFFFF"/>'
      '<circle cx="17" cy="17.5" r="1.8" fill="#FFFFFF"/>',
  '#9CA3AF',
  width: '1.8',
);

final checkWhiteSvg = _outline(
  '<path d="m5 12 5 5 9-10"/>',
  '#FFFFFF',
  width: '3.4',
);

final qcPhotoSvg = _outline(
  '<rect x="3" y="5" width="18" height="14" rx="2.5"/><circle cx="9" cy="10.5" r="1.6"/>'
      '<path d="m4 17 5-4.5 4 3.5 3-2.5 4 3.5"/>',
  '#FFFFFF',
);
