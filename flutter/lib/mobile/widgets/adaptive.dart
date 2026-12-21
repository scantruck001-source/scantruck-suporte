import 'package:flutter/material.dart';

/// Landscape phones and tablets. The bottom bar costs too much height there.
bool useSideNavigation(BuildContext context) =>
    MediaQuery.of(context).size.width >= 600;

class AdaptiveBody extends StatelessWidget {
  const AdaptiveBody({
    Key? key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.selectedColor,
    required this.unselectedColor,
    required this.child,
  }) : super(key: key);

  final List<({Widget icon, String label})> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color selectedColor;
  final Color unselectedColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
      child: Row(children: [
        if (useSideNavigation(context)) ...[
          _buildRail(),
          const VerticalDivider(width: 1, thickness: 1),
        ],
        // Keyed so that rotating the device keeps the state of the page.
        Expanded(key: const ValueKey('page'), child: child),
      ]),
    );
  }

  // NavigationRail doesn't scroll by itself and overflows on short screens.
  Widget _buildRail() => LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: NavigationRail(
                labelType: NavigationRailLabelType.all,
                backgroundColor: Colors.transparent,
                indicatorColor: Colors.transparent,
                selectedIconTheme: IconThemeData(color: selectedColor),
                unselectedIconTheme: IconThemeData(color: unselectedColor),
                selectedLabelTextStyle:
                    TextStyle(color: selectedColor, fontSize: 12),
                unselectedLabelTextStyle:
                    TextStyle(color: unselectedColor, fontSize: 12),
                destinations: [
                  for (final d in destinations)
                    NavigationRailDestination(
                        icon: d.icon, label: Text(d.label)),
                ],
                selectedIndex: selectedIndex,
                onDestinationSelected: onSelected,
              ),
            ),
          ),
        ),
      );
}

/// One column on a phone, two side by side when there is room for both.
class AdaptiveColumns extends StatelessWidget {
  const AdaptiveColumns({Key? key, required this.first, required this.second})
      : super(key: key);

  final List<Widget> first;
  final List<Widget> second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 640) {
        return Column(children: [...first, ...second]);
      }
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(children: first)),
              Expanded(child: Column(children: second)),
            ],
          ),
        ),
      );
    });
  }
}

/// Shrinks the ID and password instead of cutting them on narrow screens.
class ShrinkText extends StatelessWidget {
  const ShrinkText(this.text, {Key? key, this.style}) : super(key: key);

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Flexible(
        child: FittedBox(
            fit: BoxFit.scaleDown, child: Text(text, style: style)),
      );
}
