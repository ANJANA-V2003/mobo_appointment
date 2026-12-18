import 'package:flutter/material.dart';

class EditBookingDropdownField extends StatelessWidget {
  final String label;
  final String value;
  final GlobalKey fieldKey;
  final LayerLink layerLink;
  final VoidCallback onTap;

  const EditBookingDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.fieldKey,
    required this.layerLink,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          CompositedTransformTarget(
            link: layerLink,
            child: InkWell(
              key: fieldKey,
              onTap: onTap,
              child: InputDecorator(
                isEmpty: value.isEmpty,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 16,
                  ),
                  suffixIcon: const Icon(Icons.keyboard_arrow_down),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
                child: Text(
                  value.isEmpty ? 'Select $label' : value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: value.isEmpty
                        ? Colors.grey.shade500
                        : Colors.black87,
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
