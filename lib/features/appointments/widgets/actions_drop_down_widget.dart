import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

class ActionsDropdown extends StatefulWidget {
  final VoidCallback onSendEmail;
  final VoidCallback onCheckIn;
  final VoidCallback onNoShow;
  final VoidCallback onCancel;

  const ActionsDropdown({
    super.key,
    required this.onSendEmail,
    required this.onCheckIn,
    required this.onNoShow,
    required this.onCancel,
  });

  @override
  State<ActionsDropdown> createState() => _ActionsDropdownState();
}

class _ActionsDropdownState extends State<ActionsDropdown> {
  final OverlayPortalController overlayController = OverlayPortalController();

  final LayerLink layerLink = LayerLink();

  Widget _buildActionItem({
    required String title,
    // required IconData icon,
    required VoidCallback onTap,
    Color color = Colors.black87,
  }) {
    return InkWell(
      onTap: () {
        overlayController.hide();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            // Icon(icon, size: 18, color: color),
            // const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: overlayController,
      overlayChildBuilder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: overlayController.hide,
              ),
            ),
            CompositedTransformFollower(
              link: layerLink,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              offset: const Offset(0, -32),
              child: Material(
                color: Colors.white,
                elevation: 6,
                borderRadius: BorderRadius.circular(8),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  width: 190,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildActionItem(
                        title: 'Send Email',
                        // icon: Icons.email_outlined,
                        onTap: widget.onSendEmail,
                      ),
                      _buildActionItem(
                        title: 'Check In',
                        // icon: Icons.check_circle_outline,
                        onTap: widget.onCheckIn,
                      ),
                      _buildActionItem(
                        title: 'No Show',
                        // icon: Icons.person_off_outlined,
                        onTap: widget.onNoShow,
                      ),
                      // const Divider(height: 1),
                      _buildActionItem(
                        title: 'Cancel',
                        // icon: Icons.cancel_outlined,
                        color: Colors.red,
                        onTap: widget.onCancel,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: CompositedTransformTarget(
        link: layerLink,
        child: GestureDetector(
          onTap: overlayController.toggle,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: HugeIcon(
              icon: HugeIcons.strokeRoundedEllipsisVertical,
              size: 25,
              color: Colors.grey.shade500,
            ),
          ),
        ),
      ),
    );
  }
}
