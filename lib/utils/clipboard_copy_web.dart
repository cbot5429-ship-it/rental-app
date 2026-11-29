import 'dart:html' as html;

/// Web fallback for non-secure contexts where `navigator.clipboard` is blocked.

Future<bool> copyTextToClipboard(String text) async {
  try {
    final textarea = html.TextAreaElement();
    textarea.value = text;
    textarea.style.position = 'fixed';
    textarea.style.left = '-9999px';
    html.document.body?.append(textarea);
    textarea.select();
    final ok = html.document.execCommand('copy');
    textarea.remove();
    return ok;
  } catch (_) {
    return false;
  }
}
