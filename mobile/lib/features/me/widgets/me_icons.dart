// Icons of the Account canvas (Account.dc.html), copied verbatim.

String _icon(String body, {String extra = ''}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" $extra>'
    '$body</svg>';

final settingsSvg = _icon(
  '<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 0 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 0 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 0 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 0 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"/>',
  extra: 'fill="none" stroke="#222222" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"',
);

final walletSvg = _icon(
  '<path d="M4 7.5A2.5 2.5 0 0 1 6.5 5h11A2.5 2.5 0 0 1 20 7.5v9a2.5 2.5 0 0 1-2.5 2.5h-11A2.5 2.5 0 0 1 4 16.5z" fill="#CF0C02"/>'
  '<path d="M6.5 5 15 2.6c.9-.3 1.8.4 1.8 1.4V5" fill="#FF8A3D"/>'
  '<path d="M14.5 10.5h5.5v4h-5.5a2 2 0 0 1 0-4z" fill="#FF8A3D"/>'
  '<circle cx="15" cy="12.5" r=".9" fill="#FFFFFF"/>',
);

/// Small chevron next to "Wallet balance".
final walletChevronSvg = _icon(
  '<path d="m9 6 6 6-6 6"/>',
  extra:
      'fill="none" stroke="#9CA3AF" stroke-width="2.4" stroke-linecap="round"',
);

final closeSvg = _icon(
  '<path d="M6 6l12 12M18 6 6 18"/>',
  extra:
      'fill="none" stroke="#8A8F98" stroke-width="2.4" stroke-linecap="round"',
);

final purchaseIcons = <String>[
  // Pending Payment
  _icon(
    '<path d="M4 7.5A2.5 2.5 0 0 1 6.5 5h11A2.5 2.5 0 0 1 20 7.5v9a2.5 2.5 0 0 1-2.5 2.5h-11A2.5 2.5 0 0 1 4 16.5z" fill="#CF0C02"/>'
    '<path d="M14.5 10.5h5.5v4h-5.5a2 2 0 0 1 0-4z" fill="#FF8A3D"/>'
    '<circle cx="15" cy="12.5" r=".9" fill="#FFFFFF"/>',
  ),
  // Awaiting receipt
  _icon(
    '<rect x="1.8" y="6" width="12.4" height="10" rx="2" fill="#CF0C02"/>'
    '<path d="M14.2 9h3.6c.5 0 1 .3 1.3.7l2.4 3.3c.2.3.3.6.3.9V15a1 1 0 0 1-1 1h-6.6z" fill="#FF8A3D"/>'
    '<circle cx="6" cy="17" r="2.2" fill="#222222"/>'
    '<circle cx="17.4" cy="17" r="2.2" fill="#222222"/>',
  ),
  // Stored
  _icon(
    '<path d="M11 2.6a2.2 2.2 0 0 1 2 0l6.8 3.5c.7.4 1.2 1.1 1.2 2v7.8c0 .8-.5 1.6-1.2 2L13 21.4a2.2 2.2 0 0 1-2 0l-6.8-3.5A2.3 2.3 0 0 1 3 15.9V8.1c0-.8.5-1.6 1.2-2z" fill="#CF0C02"/>'
    '<path d="M3.5 7.4 12 11.8l8.5-4.4M12 11.8v9.6" fill="none" stroke="#FFFFFF" stroke-width="1.4" stroke-linejoin="round"/>'
    '<circle cx="18" cy="17.5" r="4.2" fill="#FF8A3D" stroke="#FFFFFF" stroke-width="1.4"/>'
    '<path d="m16.2 17.6 1.3 1.2 2.4-2.5" fill="none" stroke="#FFFFFF" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
  ),
  // Returns and Refunds
  _icon(
    '<rect x="3.5" y="4" width="17" height="16" rx="3" fill="#CF0C02"/>'
    '<path d="M9.5 8.5 6.5 11.5l3 3" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>'
    '<path d="M7 11.5h7a3.5 3.5 0 0 1 0 7h-2" fill="none" stroke="#FF8A3D" stroke-width="2" stroke-linecap="round"/>',
  ),
];

final forwardingIcons = <String>[
  // Warehouse
  _icon(
    '<path d="M2.5 9.2 12 4l9.5 5.2V20a1 1 0 0 1-1 1h-17a1 1 0 0 1-1-1z" fill="#CF0C02"/>'
    '<rect x="6.5" y="12" width="11" height="9" rx="1" fill="#FFFFFF"/>'
    '<rect x="8" y="14.5" width="3.6" height="3" rx=".6" fill="#FF8A3D"/>'
    '<rect x="12.4" y="14.5" width="3.6" height="3" rx=".6" fill="#FF8A3D"/>'
    '<rect x="10.2" y="17.9" width="3.6" height="3" rx=".6" fill="#FF8A3D"/>',
  ),
  // Processing
  _icon(
    '<rect x="4.5" y="4" width="15" height="17" rx="2.6" fill="#CF0C02"/>'
    '<rect x="8.5" y="2.6" width="7" height="3.6" rx="1.4" fill="#FF8A3D"/>'
    '<path d="M8 11h8M8 14.5h5" stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round"/>',
  ),
  // Pending payment
  _icon(
    '<circle cx="12" cy="12" r="9" fill="#CF0C02"/>'
    '<circle cx="12" cy="12" r="6.2" fill="#FF8A3D"/>'
    '<path d="M13.8 9.6c-.4-.6-1.1-.9-1.9-.9-1.1 0-1.9.6-1.9 1.4 0 1.9 3.9 1 3.9 3 0 .9-.9 1.5-2 1.5-.9 0-1.6-.4-2-1M12 7.6v1.1M12 15.6v1.1" fill="none" stroke="#FFFFFF" stroke-width="1.4" stroke-linecap="round"/>',
  ),
  // Pending Shipment
  _icon(
    '<path d="M11 2.6a2.2 2.2 0 0 1 2 0l6.8 3.5c.7.4 1.2 1.1 1.2 2v7.8c0 .8-.5 1.6-1.2 2L13 21.4a2.2 2.2 0 0 1-2 0l-6.8-3.5A2.3 2.3 0 0 1 3 15.9V8.1c0-.8.5-1.6 1.2-2z" fill="#FF8A3D"/>'
    '<path d="M3.5 7.4 12 11.8l8.5-4.4M12 11.8v9.6" fill="none" stroke="#FFFFFF" stroke-width="1.4" stroke-linejoin="round"/>'
    '<path d="m7.6 4.7 8.6 4.5v3.4" fill="none" stroke="#CF0C02" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>',
  ),
  // On the Way
  _icon(
    '<circle cx="11" cy="13" r="8.5" fill="#FFD9C2"/>'
    '<path d="M2.6 13h16.8M11 4.5c2.3 2.4 3.4 5.2 3.4 8.5s-1.1 6.1-3.4 8.5M11 4.5C8.7 6.9 7.6 9.7 7.6 13s1.1 6.1 3.4 8.5" fill="none" stroke="#FF8A3D" stroke-width="1.2"/>'
    '<path d="m13.2 6.2 7.6-3.4c.7-.3 1.4.4 1.1 1.1l-3.4 7.6-1.7-1.7-1.9 1.9.2 1.6-1 1-.9-2.1-2.1-.9 1-1 1.6.2 1.9-1.9z" fill="#CF0C02"/>',
  ),
  // Received
  _icon(
    '<path d="M3 10.5 12 4l9 6.5V20a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z" fill="#CF0C02"/>'
    '<circle cx="12" cy="14.5" r="4.6" fill="#FF8A3D"/>'
    '<path d="m9.9 14.6 1.5 1.4 2.8-2.9" fill="none" stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>',
  ),
];

final serviceIcons = <String>[
  // Addresses
  _icon(
    '<path d="M12 21s-7.5-6.6-7.5-12a7.5 7.5 0 0 1 15 0c0 5.4-7.5 12-7.5 12z" fill="#FF6A00"/>'
    '<circle cx="12" cy="9" r="2.8" fill="#FFFFFF"/>',
  ),
  // Favorites
  _icon(
    '<path d="M12 20.5s-8.5-5-8.5-11A4.8 4.8 0 0 1 12 6.6a4.8 4.8 0 0 1 8.5 2.9c0 6-8.5 11-8.5 11z" fill="#FF6A00"/>'
    '<path d="M8 9.6a2 2 0 0 1 2-1.6" stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" fill="none"/>',
  ),
  // History
  _icon(
    '<circle cx="12" cy="12" r="9" fill="#FF6A00"/>'
    '<path d="M12 7.5V12l3 2" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" fill="none"/>',
  ),
  // Help center
  _icon(
    '<circle cx="12" cy="12" r="9" fill="#FF6A00"/>'
    '<path d="M9.6 9.4a2.5 2.5 0 1 1 3.4 2.3c-.6.3-1 .8-1 1.5v.6" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round" fill="none"/>'
    '<circle cx="12" cy="16.8" r="1.1" fill="#FFFFFF"/>',
  ),
  // Freight Estimator (calculator)
  _icon(
    '<rect x="4.5" y="2.5" width="15" height="19" rx="3" fill="#FF6A00"/>'
    '<rect x="7.5" y="5.5" width="9" height="3.6" rx="1" fill="#FFFFFF"/>'
    '<circle cx="8.8" cy="13" r="1.1" fill="#FFFFFF"/>'
    '<circle cx="12" cy="13" r="1.1" fill="#FFFFFF"/>'
    '<circle cx="15.2" cy="13" r="1.1" fill="#FFFFFF"/>'
    '<circle cx="8.8" cy="17" r="1.1" fill="#FFFFFF"/>'
    '<circle cx="12" cy="17" r="1.1" fill="#FFFFFF"/>'
    '<circle cx="15.2" cy="17" r="1.1" fill="#FFFFFF"/>',
  ),
  // Fill & Buy (clipboard with lines)
  _icon(
    '<rect x="5" y="4.5" width="14" height="17" rx="3" fill="#FF6A00"/>'
    '<rect x="8.5" y="2.5" width="7" height="4" rx="1.4" fill="#FF8A3D"/>'
    '<path d="M8.6 11.5h6.8M8.6 15.5h4.2" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round" fill="none"/>',
  ),
];
