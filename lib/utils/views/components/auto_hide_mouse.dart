import 'dart:async';

import 'package:flutter/material.dart';

/// Hides the mouse cursor after a short idle period and restores it on the next
/// pointer event. Desktop UIs are often driven by keyboard or remote, so an
/// idle cursor only gets in the way.
class AutoHideMouse extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const AutoHideMouse(
      {super.key,
      required this.child,
      this.delay = const Duration(seconds: 2)});

  @override
  State<AutoHideMouse> createState() => _AutoHideMouseState();
}

class _AutoHideMouseState extends State<AutoHideMouse> {
  Timer? _timer;
  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    _timer = Timer(widget.delay, () {
      if (mounted && !_hidden) setState(() => _hidden = true);
    });
  }

  void _show() {
    if (_hidden) setState(() => _hidden = false);
    _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: (_) => _show(),
      onPointerMove: (_) => _show(),
      onPointerDown: (_) => _show(),
      onPointerSignal: (_) => _show(),
      child: MouseRegion(
        cursor: _hidden ? SystemMouseCursors.none : MouseCursor.defer,
        child: widget.child,
      ),
    );
  }
}
