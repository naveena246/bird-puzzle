import 'package:material_ui/material_ui.dart';

/// A tall column that is centred when it fits and scrolls when it does not.
///
/// The side panels of the landscape layouts use this, so a short screen (or a
/// very long translation) can never overflow: the panel just scrolls a little.
class SideScroll extends StatelessWidget {
  const SideScroll({
    super.key,
    required this.child,
    this.alignment = MainAxisAlignment.center,
  });
  final Widget child;
  final MainAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Column(
            mainAxisAlignment: alignment,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [child],
          ),
        ),
      ),
    );
  }
}
