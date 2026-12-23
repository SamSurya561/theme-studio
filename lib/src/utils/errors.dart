/// Turns an error into a short, plain sentence (null = show nothing).
/// The app sets this once with `ThemeStudio.start(friendlyError: ...)`.
String? Function(Object error) studioErrorText = (e) => 'Something went wrong. Please try again.';

String? friendlyError(Object e) => studioErrorText(e);

/// [lead] + the reason: "Could not save. No internet."
String? friendlyErrorWith(String lead, Object e) {
  final m = friendlyError(e);
  return m == null ? null : '$lead $m';
}
