import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _seenKey = 'intro_seen';

const _steps = [
  (Icons.mood, 'Check in', 'Log how you feel and see your week at a glance.'),
  (Icons.air, 'Slow down', 'Breathing, meditation and calming exercises are one tap away.'),
  (Icons.support, 'Get help', 'The help button shows people you can contact when things feel heavy.'),
];

/// Shows a short introduction the first time, then [child] from then on.
class IntroGate extends StatefulWidget {
  const IntroGate({super.key, required this.child});

  final Widget child;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {
  bool? _seen;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) setState(() => _seen = prefs.getBool(_seenKey) ?? false);
    });
  }

  Future<void> _finish() async {
    setState(() => _seen = true);
    await (await SharedPreferences.getInstance()).setBool(_seenKey, true);
  }

  @override
  Widget build(BuildContext context) {
    if (_seen == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_seen!) return widget.child;
    final (icon, title, text) = _steps[_step];
    final last = _step == _steps.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _finish, child: const Text('Skip')),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(icon, size: 72, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 24),
                      Semantics(
                        header: true,
                        child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
                      ),
                      const SizedBox(height: 12),
                      Text(text, textAlign: TextAlign.center),
                      const SizedBox(height: 24),
                      Text('Step ${_step + 1} of ${_steps.length}'),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: FilledButton(
                onPressed: last ? _finish : () => setState(() => _step++),
                child: Text(last ? 'Get started' : 'Next'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
