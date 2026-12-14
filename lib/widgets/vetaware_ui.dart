import 'package:flutter/material.dart';

/// Opt-in design system for redesigned screens. The Home dashboard and its
/// bottom navigation do not use this scope and retain their current styling.
class VetAwareUi {
  static const teal = Color(0xFF16B8A6);
  static const cloud = Color(0xFFF7FAFC);
  static const slate = Color(0xFF65758B);
  static const ink = Color(0xFF243447);

  static ThemeData theme(BuildContext context) {
    final base = Theme.of(context);
    final scheme = base.colorScheme.copyWith(
      primary: teal,
      onPrimary: Colors.white,
      secondary: teal,
      surface: cloud,
      onSurface: ink,
      outline: const Color(0xFFD9E1E8),
    );
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: cloud,
      canvasColor: cloud,
      cardColor: Colors.white,
      dividerColor: const Color(0xFFD9E1E8),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: teal,
        selectionColor: Color(0x5516B8A6),
        selectionHandleColor: teal,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        labelStyle: const TextStyle(color: slate, fontWeight: FontWeight.w600),
        hintStyle: const TextStyle(color: slate),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(const Color(0xFFD9E1E8)),
        enabledBorder: border(const Color(0xFFD9E1E8)),
        focusedBorder: border(teal, 1.8),
        errorBorder: border(const Color(0xFFCC5260)),
        focusedErrorBorder: border(const Color(0xFFCC5260), 1.8),
        disabledBorder: border(const Color(0xFFE8EDF2)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _buttonStyle(teal, Colors.white),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: _buttonStyle(teal, Colors.white),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _buttonStyle(Colors.white, ink, outlined: true),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFFE4F6F3),
        labelStyle: const TextStyle(color: slate, fontWeight: FontWeight.w600),
        side: const BorderSide(color: Color(0xFFD9E1E8)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: cloud,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static ButtonStyle _buttonStyle(Color background, Color foreground,
      {bool outlined = false}) {
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 50)),
      padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
      foregroundColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.disabled)
              ? slate.withValues(alpha: .55)
              : foreground),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return const Color(0xFFE8EDF2);
        if (states.contains(WidgetState.pressed)) return teal.withValues(alpha: .82);
        if (states.contains(WidgetState.hovered) && !outlined) return const Color(0xFF119A8C);
        return background;
      }),
      side: WidgetStateProperty.resolveWith((states) => outlined
          ? BorderSide(color: states.contains(WidgetState.focused) ? teal : const Color(0xFFD9E1E8), width: states.contains(WidgetState.focused) ? 1.8 : 1)
          : BorderSide.none),
      textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w700)),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      animationDuration: const Duration(milliseconds: 190),
    );
  }
}

class VetAwareUiScope extends StatelessWidget {
  final Widget child;
  const VetAwareUiScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Theme(
        data: VetAwareUi.theme(context),
        child: child,
      );
}

/// Adds restrained press scaling without taking over the child's callbacks.
class VetAwarePress extends StatefulWidget {
  final Widget child;
  const VetAwarePress({super.key, required this.child});

  @override
  State<VetAwarePress> createState() => _VetAwarePressState();
}

class _VetAwarePressState extends State<VetAwarePress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? .985 : 1,
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}
