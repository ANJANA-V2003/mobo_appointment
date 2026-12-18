import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

class ActionsDropdown extends StatefulWidget {
  // final VoidCallback onSendEmail;
  final VoidCallback onCheckIn;
  final VoidCallback onNoShow;
  final VoidCallback onCancel;
  final bool isCheckInDisabled;
  final bool isNoShowDisabled;

  const ActionsDropdown({
    super.key,
    // required this.onSendEmail,
    required this.onCheckIn,
    required this.onNoShow,
    required this.onCancel,
    this.isCheckInDisabled = false,
    this.isNoShowDisabled = false,
  });

  @override
  State<ActionsDropdown> createState() => _ActionsDropdownState();
}

class _ActionsDropdownState extends State<ActionsDropdown> {
  final OverlayPortalController overlayController = OverlayPortalController();

  final LayerLink layerLink = LayerLink();

  Widget _buildActionItem({
    required String title,
    IconData? icon, // add icons when needed
    required VoidCallback onTap,
    bool isDisabled = false,
    Color color = Colors.black87,
  }) {
    return InkWell(
      onTap: isDisabled
          ? null
          : () {
              overlayController.hide();
              onTap();
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDisabled ? Colors.grey.shade400 : color,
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
                        title: 'Check In',
                        onTap: widget.onCheckIn,
                        isDisabled: widget.isCheckInDisabled,
                        icon: null,
                      ),

                      _buildActionItem(
                        title: 'No Show',
                        onTap: widget.onNoShow,
                        isDisabled: widget.isNoShowDisabled,
                        icon: null,
                      ),
                      _buildActionItem(
                        title: 'Cancel',
                        color: Colors.red,
                        onTap: widget.onCancel,
                        icon: null,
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
              size: 28,
              color: Colors.grey.shade500,
            ),
          ),
        ),
      ),
    );
  }
}
