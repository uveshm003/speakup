import 'package:flutter/material.dart';

/// Pinned title bar shared by the tab screens.
class PageHeader extends StatelessWidget {
  const PageHeader({required this.title, super.key, this.actions});

  final String title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      toolbarHeight: 64,
      title: Text(title, style: Theme.of(context).textTheme.headlineLarge),
      actions: actions,
    );
  }
}
