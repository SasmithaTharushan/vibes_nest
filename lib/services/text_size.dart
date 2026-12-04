import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Extra text scaling chosen in the app, on top of the phone's own setting.
enum TextSize {
  standard('Standard', 1),
  large('Large', 1.15),
  extraLarge('Extra large', 1.3);

  const TextSize(this.label, this.factor);
  final String label;
  final double factor;

  static const _key = 'text_size';
  static final current = ValueNotifier<TextSize>(standard);

  static Future<void> load() async {
    final saved = (await SharedPreferences.getInstance()).getString(_key);
    current.value = values.firstWhere((s) => s.name == saved, orElse: () => standard);
  }

  static Future<void> choose(TextSize size) async {
    current.value = size;
    await (await SharedPreferences.getInstance()).setString(_key, size.name);
  }

  /// Wraps the whole app so every screen follows the choice.
  static Widget apply(BuildContext context, Widget? child) =>
      ValueListenableBuilder<TextSize>(
        valueListenable: current,
        builder: (context, size, _) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler:
                  TextScaler.linear(media.textScaler.scale(1) * size.factor),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      );
}
