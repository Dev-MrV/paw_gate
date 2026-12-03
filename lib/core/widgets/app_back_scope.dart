import 'package:flutter/widgets.dart';

/// Coordinates back-button handling between [MainShell] and active tab views
/// so sub-views (like order history, vet chat, or map search) pop before
/// switching tabs or exiting the app.
class AppBackScope extends InheritedWidget {
  const AppBackScope({
    super.key,
    required this.onRegister,
    required this.onUnregister,
    required super.child,
  });

  final void Function(int tabIndex, bool Function() handler) onRegister;
  final void Function(int tabIndex) onUnregister;

  static AppBackScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppBackScope>();
  }

  @override
  bool updateShouldNotify(AppBackScope oldWidget) => false;
}
