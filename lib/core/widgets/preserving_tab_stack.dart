import 'package:flutter/material.dart';

/// Shows one child at a time and keeps each visited child alive while hidden.
///
/// A child is only built the first time it is shown, so tabs the user never
/// opens do no network or layout work. Once built, a child keeps its state.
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

class _PreservingTabStackState extends State<PreservingTabStack> {
  final Set<int> _visited = {};

  @override
  void initState() {
    super.initState();
    _visited.add(widget.index);
  }

  @override
  void didUpdateWidget(covariant PreservingTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    _visited.add(widget.index);
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          for (var childIndex = 0;
              childIndex < widget.children.length;
              childIndex++)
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
                        child: widget.children[childIndex],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      );
}
