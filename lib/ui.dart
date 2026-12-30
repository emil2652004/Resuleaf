import 'package:material_ui/material_ui.dart';

/// The colors, theme and shared parts that every screen is built from.

const Color appBackground = Color(0xFF080B16);
const Color appSurface = Color(0xFF11182B);

/// A box inside a card.
const Color appSurfaceHigh = Color(0xFF172038);

/// Text fields. Darker than a card, so that they stand out on one.
const Color appField = Color(0xFF0C1120);
const Color appBorder = Color(0xFF252E48);

const Color appBlue = Color(0xFF657BFF);

/// Links and text buttons: lighter than [appBlue], to read well when small.
const Color appLink = Color(0xFF93A2FF);
const Color appPurple = Color(0xFFA56BFF);
const Color appGreen = Color(0xFF28D49B);
const Color appAmber = Color(0xFFFFB45E);
const Color appMuted = Color(0xFF929BB5);

/// Behind the most important box of a screen. White text is readable on it.
const appGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF3549B8), Color(0xFF633C9B), Color(0xFF25214F)],
);

/// Smaller text on [appGradient].
const Color appOnGradient = Color(0xFFE6E6F7);

const _cardRadius = 20.0;
const _controlRadius = 15.0;

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: appBlue,
        brightness: Brightness.dark,
      ).copyWith(
        primary: appBlue,
        // Dark, because white on this blue is hard to read.
        onPrimary: appBackground,
        secondary: appPurple,
        surface: appBackground,
        onSurfaceVariant: appMuted,
        outline: appMuted,
        outlineVariant: appBorder,
      );
  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(_controlRadius),
  );
  // Changed from the usual styles, to keep their font.
  final text = ThemeData(brightness: Brightness.dark).textTheme;
  final buttonText = text.labelLarge!.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  final titleText = text.titleLarge!.copyWith(
    color: Colors.white,
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );
  final navigationText = text.labelMedium!.copyWith(fontSize: 12);
  OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: appBackground,
    appBarTheme: AppBarTheme(
      backgroundColor: appBackground,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: titleText,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        shape: controlShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: appLink,
        minimumSize: const Size(64, 50),
        side: const BorderSide(color: Color(0xFF3A4675)),
        shape: controlShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: appLink,
        textStyle: buttonText.copyWith(fontSize: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: appField,
      contentPadding: const EdgeInsets.all(16),
      labelStyle: const TextStyle(color: appMuted),
      floatingLabelStyle: const TextStyle(color: appMuted),
      prefixIconColor: appMuted,
      suffixIconColor: appMuted,
      errorMaxLines: 3,
      border: fieldBorder(appBorder),
      enabledBorder: fieldBorder(appBorder),
      disabledBorder: fieldBorder(appBorder),
      focusedBorder: fieldBorder(appBlue, 1.5),
      errorBorder: fieldBorder(scheme.error),
      focusedErrorBorder: fieldBorder(scheme.error, 1.5),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: appSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: appBorder),
      ),
      titleTextStyle: titleText,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: appBackground,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: Color(0xFF3A4675),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: appSurfaceHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: appBorder),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: appSurfaceHigh,
      contentTextStyle: text.bodyMedium!.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: appBorder),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: appSurface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: appBlue.withValues(alpha: 0.2),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? appLink : appMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? navigationText.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              )
            : navigationText.copyWith(color: appMuted),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: appBorder,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: appBlue),
  );
}

/// The main button of a screen.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: icon == null ? null : Icon(icon),
      label: Text(label, textAlign: TextAlign.center),
      style: FilledButton.styleFrom(
        minimumSize: const Size(double.infinity, 54),
      ),
    );
  }
}

/// An icon on a tinted square.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color = appBlue, this.size = 42});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}

/// The picture at the top of a screen: an icon in a soft ring of light.
class HeroIcon extends StatelessWidget {
  const HeroIcon(this.icon, {super.key, this.color = appBlue, this.size = 150});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.32),
              color.withValues(alpha: 0.1),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.62, 1],
          ),
        ),
        child: Container(
          width: size * 0.54,
          height: size * 0.54,
          decoration: BoxDecoration(
            color: Color.alphaBlend(color.withValues(alpha: 0.2), appSurface),
            borderRadius: BorderRadius.circular(size * 0.17),
            border: Border.all(color: color.withValues(alpha: 0.55)),
          ),
          child: Icon(icon, color: color, size: size * 0.29),
        ),
      ),
    );
  }
}

/// A box for things that belong together. It can be tapped if [onTap] is set.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.borderColor = appBorder,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Material(
      color: appSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}

/// A row in a list: a picture, a title, text under it, and maybe a control.
class AppTile extends StatelessWidget {
  const AppTile({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.titleLines,
    this.below,
    this.trailing,
    this.onTap,
  });

  final Widget leading;
  final String title;
  final String? subtitle;

  /// Cuts the title off after this many lines.
  final int? titleLines;

  /// Shown under the subtitle.
  final Widget? below;

  /// An arrow, if this is null and the row can be tapped.
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final end =
        trailing ??
        (onTap == null
            ? null
            : const Padding(
                padding: EdgeInsets.only(right: 6),
                child: Icon(Icons.chevron_right, color: appMuted),
              ));
    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.fromLTRB(14, 14, end == null ? 14 : 6, 14),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: titleLines,
                  overflow: titleLines == null ? null : TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      color: appMuted,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
                if (below != null) ...[const SizedBox(height: 8), below!],
              ],
            ),
          ),
          if (end != null) ...[const SizedBox(width: 6), end],
        ],
      ),
    );
  }
}

/// The title at the top of a tab.
class PageHeading extends StatelessWidget {
  const PageHeading(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: const TextStyle(color: appMuted)),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// The title of a part of a screen, with an optional link.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    // The link moves to its own line when text is large.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    );
  }
}

/// A quiet box with something the user should know.
class InfoNote extends StatelessWidget {
  const InfoNote(
    this.text, {
    super.key,
    this.icon = Icons.info_outline,
    this.color = appMuted,
  });

  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 13, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// What a list shows when there is nothing in it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon = Icons.description_outlined,
    required this.title,
    required this.text,
    required this.button,
    required this.onPressed,
  });

  final IconData icon;
  final String title, text, button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        HeroIcon(icon, size: 120),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 6),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: appMuted, height: 1.4),
        ),
        const SizedBox(height: 18),
        OutlinedButton(
          onPressed: onPressed,
          child: Text(button, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

/// A short word on a tinted background.
class AppPill extends StatelessWidget {
  const AppPill(this.text, {super.key, this.color = appLink});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
