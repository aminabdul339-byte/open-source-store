// SVGs of the search boards (canvas SearchEntry / Search / SearchImage).

const searchGlassIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#8A8F98" stroke-width="2.2" stroke-linecap="round">'
    '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.6-3.6"/></svg>';

const searchCameraIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#8A8F98" stroke-width="1.9" stroke-linejoin="round">'
    '<path d="M4 8.2a1.6 1.6 0 0 1 1.6-1.6h2.2l1.4-2.2h5.6l1.4 2.2h2.2A1.6 1.6 '
    '0 0 1 20 8.2v9.6a1.6 1.6 0 0 1-1.6 1.6H5.6A1.6 1.6 0 0 1 4 17.8z"/>'
    '<circle cx="12" cy="12.8" r="3.4"/></svg>';

const searchClearIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<circle cx="12" cy="12" r="9" fill="#C4C8CE"/>'
    '<path d="m9 9 6 6M15 9l-6 6" stroke="#FFFFFF" stroke-width="2" '
    'stroke-linecap="round"/></svg>';

const searchTrashIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#8A8F98" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="M3 6h18"/><path d="M8 6V4h8v2"/>'
    '<path d="M19 6l-1 14H6L5 6"/><path d="M10 11v6M14 11v6"/></svg>';

/// Sliders icon in [color] (`#RRGGBB`).
String searchFilterIcon(String color) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="$color" stroke-width="2.2" stroke-linecap="round">'
    '<path d="M4 6h10M18 6h2M4 12h4M12 12h8M4 18h12"/>'
    '<circle cx="16" cy="6" r="2"/><circle cx="10" cy="12" r="2"/>'
    '<circle cx="18" cy="18" r="2"/></svg>';

/// The neutral "No products found" magnifier (no site asset).
const searchEmptyIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120" fill="none">'
    '<circle cx="52" cy="52" r="30" stroke="#D5D8DE" stroke-width="6"/>'
    '<circle cx="52" cy="52" r="22" fill="#F3F4F6"/>'
    '<path d="m75 75 24 24" stroke="#C4C8CE" stroke-width="9" '
    'stroke-linecap="round"/>'
    '<path d="M42 52h20" stroke="#C4C8CE" stroke-width="4" '
    'stroke-linecap="round"/></svg>';

/// Price sort arrows; [up] / [down] are `#RRGGBB` fills.
String searchPriceArrows({required String up, required String down}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 14">'
    '<path d="M5 1 9 5.5H1z" fill="$up"/>'
    '<path d="M5 13 1 8.5h8z" fill="$down"/></svg>';
