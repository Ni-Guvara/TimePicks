import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RecordButton extends StatefulWidget {
  final VoidCallback onPressed;
  final VoidCallback? onLongPressStart;
  final VoidCallback? onLongPressEnd;
  final bool isRecording;
  final double size;

  const RecordButton({
    super.key,
    required this.onPressed,
    this.onLongPressStart,
    this.onLongPressEnd,
    this.isRecording = false,
    this.size = 140,
  });

  @override
  State<RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<RecordButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    if (widget.isRecording) {
      _animationController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(RecordButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !oldWidget.isRecording) {
      _animationController.repeat(reverse: true);
    } else if (!widget.isRecording && oldWidget.isRecording) {
      _animationController.stop();
      _animationController.reset();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTap: widget.onPressed,
        onLongPressStart: (_) {
          widget.onLongPressStart?.call();
        },
        onLongPressEnd: (_) {
          widget.onLongPressEnd?.call();
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.isRecording ? AppTheme.errorRed : AppTheme.white,
            boxShadow: [
              BoxShadow(
                color: AppTheme.textDark.withOpacity(0.15),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              widget.isRecording ? Icons.stop : Icons.mic,
              size: widget.size * 0.4,
              color: widget.isRecording ? AppTheme.white : AppTheme.primaryPink,
            ),
          ),
        ),
      ),
    );
  }
}
