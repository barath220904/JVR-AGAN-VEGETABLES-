import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Inserts [gap] between children (the design uses 12-14 px between cards).
List<Widget> gapped(List<Widget> children, {double gap = 14}) {
  final out = <Widget>[];
  for (var i = 0; i < children.length; i++) {
    if (i > 0) out.add(SizedBox(height: gap));
    out.add(children[i]);
  }
  return out;
}

/// Bottom action bar (`.act`) with Cancel / Save style buttons.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.children});

  /// Use [Expanded] children to control the width ratio (e.g. flex 1 and 2).
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.border))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Row(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Standard screen: app bar, scrolling content with 16 px padding, optional
/// floating action button and bottom action bar.
///
/// Screens pass their content as a list; spacing between items is added for them.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    this.appBar,
    required this.children,
    this.bottomBar,
    this.fab,
    this.gap = 14,
    this.padding,
    this.controller,
    this.onRefresh,
  });

  final PreferredSizeWidget? appBar;
  final List<Widget> children;
  final Widget? bottomBar;
  final Widget? fab;
  final double gap;
  final EdgeInsetsGeometry? padding;
  final ScrollController? controller;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      controller: controller,
      physics: onRefresh != null ? const AlwaysScrollableScrollPhysics() : null,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: padding ?? EdgeInsets.fromLTRB(16, 16, 16, fab != null ? 88 : 16),
      children: gapped(children, gap: gap),
    );
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBar,
      body: onRefresh != null ? RefreshIndicator(onRefresh: onRefresh!, child: list) : list,
      floatingActionButton: fab,
      bottomNavigationBar: bottomBar,
    );
  }
}
