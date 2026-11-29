/// Fallback clipboard helper for non-web platforms.

/// On native platforms [Clipboard.setData] already works, so this returns false.

Future<bool> copyTextToClipboard(String text) async => false;
