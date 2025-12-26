import 'package:flutter/material.dart';

class FloatingMenuButton {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onPressed;

  const FloatingMenuButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
  });
}

class FloatingGearMenu extends StatefulWidget {
  final List<FloatingMenuButton> items;
  final double buttonSize;
  final Color? backgroundColor;

  const FloatingGearMenu({
    super.key,
    required this.items,
    this.buttonSize = 48.0,
    this.backgroundColor,
  });

  @override
  State<FloatingGearMenu> createState() => _FloatingGearMenuState();
}

class _FloatingGearMenuState extends State<FloatingGearMenu>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _iconColor() {
    if (widget.backgroundColor == null) return Colors.grey[900]!;
    final lum = widget.backgroundColor!.computeLuminance();
    return lum < 0.5 ? Colors.white : Colors.grey[900]!;
  }

  void _toggle() {
    setState(() {
      _expanded = !_expanded;
      if (_expanded) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;
    final navBarHeight = 72.0 + padding.bottom; // fixed-type with labels
    final right = 16.0;
    final bottom = navBarHeight + 4.0; // sit right above nav bar

    // Build vertical column of action buttons stacked above gear
    final gap = 8.0;
    final actionButtons = <Widget>[];
    
    for (int i = 0; i < widget.items.length; i++) {
      final item = widget.items[i];
      // Calculate position: each button is (buttonSize + gap) above the previous one
      // First button (i=0) is directly above gear button
      final buttonBottom = bottom + widget.buttonSize + gap + (widget.buttonSize + gap) * i;
      
      // Animation: items appear from bottom to top sequentially
      final delay = i / widget.items.length;
      final anim = CurvedAnimation(
        parent: _controller,
        curve: Interval(
          delay * 0.5,
          0.5 + delay * 0.5,
          curve: Curves.easeOutBack,
        ),
      );
      
      actionButtons.add(
        Positioned(
          right: right,
          bottom: buttonBottom,
          child: IgnorePointer(
            ignoring: !_expanded,
            child: AnimatedBuilder(
              animation: anim,
              builder: (context, child) {
                return Transform.scale(
                  scale: anim.value,
                  child: Opacity(
                    opacity: anim.value.clamp(0.0, 1.0),
                    child: child,
                  ),
                );
              },
              child: Tooltip(
                message: item.tooltip,
                child: Material(
                  color: item.color,
                  shape: const CircleBorder(),
                  elevation: 4,
                  child: InkWell(
                    onTap: () {
                      _toggle();
                      item.onPressed();
                    },
                    borderRadius: BorderRadius.circular(widget.buttonSize / 2),
                    child: SizedBox(
                      width: widget.buttonSize,
                      height: widget.buttonSize,
                      child: Icon(item.icon, color: Colors.white, size: widget.buttonSize * 0.5),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: size.width,
      height: size.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Action buttons above the gear
          ...actionButtons,

          // Gear button
          Positioned(
            right: right,
            bottom: bottom,
            child: Material(
              elevation: 12,
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: _toggle,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: widget.buttonSize,
                  height: widget.buttonSize,
                  child: Center(
                    child: Icon(Icons.settings, color: _iconColor(), size: widget.buttonSize * 0.6),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


