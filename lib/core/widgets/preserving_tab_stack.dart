import 'package:flutter/material.dart';

/// Shows one child at a time and keeps each visited child alive while hidden.
///
/// A child is only built the first time it is shown, so tabs the user never
/// opens do no network or layout work. Once built, a child keeps its state.
/// The newly shown tab fades in; switching tabs never rebuilds or resets a tab.
class PreservingTabStack extends StatefulWidget {
  const PreservingTabStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<PreservingTabStack> createState() => _PreservingTabStackState();
}

class _PreservingTabStackState extends State<PreservingTabStack> with SingleTickerProviderStateMixin {
  final Set<int> _visited = {};
  late final AnimationController _switch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    _visited.add(widget.index);
  }

  @override
  void didUpdateWidget(covariant PreservingTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _visited.add(widget.index);
      _switch.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _switch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _switch, curve: Curves.easeOutCubic);
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var childIndex = 0; childIndex < widget.children.length; childIndex++)
          if (_visited.contains(childIndex))
            Positioned.fill(
              key: ValueKey(childIndex),
              child: Offstage(
                offstage: childIndex != widget.index,
                child: TickerMode(
                  enabled: childIndex == widget.index,
                  child: ExcludeSemantics(
                    excluding: childIndex != widget.index,
                    child: IgnorePointer(
                      ignoring: childIndex != widget.index,
                      child: FadeTransition(
                        opacity: childIndex == widget.index ? fade : const AlwaysStoppedAnimation(1),
                        child: widget.children[childIndex],
                      ),
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
