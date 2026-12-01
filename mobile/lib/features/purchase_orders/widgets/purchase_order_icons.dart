// Icons of the Purchase Orders canvases (PurchaseOrders.dc.html,
// PurchaseOrderDetail.dc.html), copied verbatim.

String _icon(String body, String stroke, {String width = '2'}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="$stroke" stroke-width="$width" stroke-linecap="round" '
    'stroke-linejoin="round">$body</svg>';

final orderSearchSvg = _icon(
  '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>',
  '#9CA3AF',
  width: '2.2',
);

const _copyBody =
    '<rect x="9" y="9" width="12" height="12" rx="2"/>'
    '<path d="M5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1"/>';

/// The copy icon in [color] (`#RRGGBB`).
String orderCopySvg(String color) => _icon(_copyBody, color);

final orderChevronDownSvg = _icon('<path d="m6 9 6 6 6-6"/>', '#CF0C02');

final orderCloseSvg = _icon(
  '<path d="M6 6l12 12M18 6 6 18"/>',
  '#8A8F98',
  width: '2.4',
);

final orderRemarkSvg = _icon(
  '<path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/>',
  '#4B5563',
);

final orderArrowSvg = _icon(
  '<path d="M5 12h14"/><path d="m12 5 7 7-7 7"/>',
  '#FFFFFF',
);

/// Progress step icons: Purchasing, Warehouse, Dispatch, Transport; [color]
/// is `#RRGGBB`.
List<String> orderStepSvgs(String color) => [
  _icon(
    '<circle cx="8" cy="21" r="1"/><circle cx="19" cy="21" r="1"/>'
    '<path d="M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12"/>',
    color,
  ),
  _icon(
    '<path d="M22 8.35V20a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8.35A2 2 0 0 1 3.26 6.5l8-3.2a2 2 0 0 1 1.48 0l8 3.2A2 2 0 0 1 22 8.35Z"/>'
    '<path d="M6 18h12"/><path d="M6 14h12"/><rect x="6" y="10" width="12" height="12"/>',
    color,
  ),
  _icon(
    '<path d="M14 18V6a2 2 0 0 0-2-2H4a2 2 0 0 0-2 2v11a1 1 0 0 0 1 1h2"/>'
    '<path d="M15 18H9"/>'
    '<path d="M19 18h2a1 1 0 0 0 1-1v-3.65a1 1 0 0 0-.22-.624l-3.48-4.35A1 1 0 0 0 17.52 8H14"/>'
    '<circle cx="17" cy="18" r="2"/><circle cx="7" cy="18" r="2"/>',
    color,
  ),
  _icon(
    '<path d="M17.8 19.2 16 11l3.5-3.5C21 6 21.5 4 21 3c-1-.5-3 0-4.5 1.5L13 8 4.8 6.2c-.5-.1-.9.1-1.1.5l-.3.5c-.2.5-.1 1 .3 1.3L9 12l-2 3H4l-1 1 3 2 2 3 1-1v-3l3-2 3.5 5.3c.3.4.8.5 1.3.3l.5-.2c.4-.3.6-.7.5-1.2z"/>',
    color,
  ),
];
