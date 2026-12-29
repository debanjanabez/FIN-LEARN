import 'package:flutter/material.dart';
import '../quiz/quiz_module.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.55, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: const Column(mainAxisSize: MainAxisSize.min, children: [
        FinoMascot(size: 168),
        SizedBox(height: 24),
        Text('FINORA', style: TextStyle(color: purple, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 4)),
        Text('Learn. Practice. Grow.', style: TextStyle(color: darkText, fontSize: 16)),
      ]),
    )),
  );
}

class OnboardingScreen extends StatefulWidget {
  final Future<void> Function() onDone;
  const OnboardingScreen({super.key, required this.onDone});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final controller = PageController();
  int page = 0;
  bool busy = false;
  @override
  void dispose() { controller.dispose(); super.dispose(); }

  Future<void> finish() async {
    if (busy) return;
    setState(() => busy = true);
    try { await widget.onDone(); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Widget slide(bool learn) => Center(child: SingleChildScrollView(
    padding: const EdgeInsets.all(28),
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 470), child: Column(
      children: [
        Container(
          width: 240, height: 220,
          decoration: BoxDecoration(color: learn ? palePurple : const Color(0xFFFFEBC1), borderRadius: BorderRadius.circular(40)),
          child: Stack(alignment: Alignment.center, children: [
            FinoMascot(size: 145, mood: learn ? FinoMood.happy : FinoMood.celebrate),
            Positioned(top: 18, right: 18, child: CircleAvatar(radius: 28, backgroundColor: Colors.white, child: Icon(learn ? Icons.play_circle_fill_rounded : Icons.emoji_events_rounded, size: 34, color: purple))),
            Positioned(bottom: 22, left: 18, child: CircleAvatar(backgroundColor: Colors.white, child: Icon(learn ? Icons.school_rounded : Icons.bolt_rounded, color: purple))),
          ]),
        ),
        const SizedBox(height: 36),
        Text(learn ? 'Small lessons. Big money skills.' : 'Make learning a daily habit.',
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 32, color: darkText, fontWeight: FontWeight.w900, height: 1.15)),
        const SizedBox(height: 16),
        Text(learn ? 'Discover essential financial concepts through quick, engaging and swipeable video lessons.' :
          'Test your knowledge, earn XP, build daily streaks and unlock new levels as you improve your financial skills.',
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Colors.black54, height: 1.6)),
      ],
    )),
  ));

  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Column(children: [
    Padding(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), child: Row(children: [
      const Text('FINORA', style: TextStyle(color: purple, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 2)),
      const Spacer(),
      TextButton(onPressed: busy ? null : finish, child: const Text('Skip')),
    ])),
    Expanded(child: PageView(controller: controller, onPageChanged: (i) => setState(() => page = i), children: [slide(true), slide(false)])),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(2, (i) => AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.all(4), height: 8, width: page == i ? 26 : 8,
      decoration: BoxDecoration(color: page == i ? purple : lightPurple, borderRadius: BorderRadius.circular(8)),
    ))),
    Padding(padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 450), child: SizedBox(
      width: double.infinity,
      child: FilledButton(onPressed: busy ? null : page == 0 ? () => controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut) : finish,
        child: Text(page == 0 ? 'Next' : 'Get Started')),
    ))),
  ])));
}
