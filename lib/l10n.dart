/// Tiny two-language helper: every UI string is written as an Arabic/English
/// pair right where it is used, so translations stay next to their context.
library;

class Lang {
  /// True when the app shows English. Set by AppState.
  static bool en = false;
}

/// Picks the Arabic or English text for the current language.
String tr(String ar, String en) => Lang.en ? en : ar;
