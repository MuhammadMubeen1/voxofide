
import 'package:flutter/material.dart';



class RoundButton extends StatelessWidget {
  final String title;
  final VoidCallback? onTap;
  final Widget? isRequiredWidget;

  const RoundButton({
    super.key,
    required this.title,
    this.onTap, 
    this.isRequiredWidget,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onTap != null;
    return InkWell(
      onTap: onTap,
      child: Opacity(
        opacity: isEnabled ? 1.0 : 0.6,
        child: Container(
          height: 40,
          width: double.infinity,
          decoration: ShapeDecoration(
            color: const Color(0xFF007AFF),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(35),
            ),
          ),
        child: Row(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (isRequiredWidget != null) isRequiredWidget!,
            if (isRequiredWidget != null) const SizedBox(width: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}