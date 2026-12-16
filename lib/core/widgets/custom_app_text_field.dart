import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';

class CustomAppTextField extends StatefulWidget {
  final TextEditingController controller;
  final String initialProtocol;

  final Function(String) onProtocolChanged;
  final String hintText;
  final String? Function(String?)? validator;
  final bool isLoading;
  final FocusNode? focusNode;

  final Function(String) onChanged;

  const CustomAppTextField({
    super.key,
    required this.controller,
    required this.onProtocolChanged,
    this.initialProtocol = 'https://',
    this.hintText = 'Enter Server Address',
    this.validator,
    this.isLoading = false,
    required this.onChanged,
    this.focusNode,
  });

  @override
  State<CustomAppTextField> createState() => _CustomAppTextFieldState();
}

class _CustomAppTextFieldState extends State<CustomAppTextField> {
  late String selectedProtocol;

  final OverlayPortalController protocolOverlayController =
  OverlayPortalController();

  final LayerLink protocolLayerLink = LayerLink();

  Widget _buildProtocolOption(String protocol) {
    return InkWell(
      onTap: () {
        setState(() {
          selectedProtocol = protocol;
        });

        widget.onProtocolChanged(protocol);

        protocolOverlayController.hide();
      },

      child: Container(
        width: double.infinity,
        height: 50,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16),

        child: Text(
          protocol,
          style: TextStyle(
            fontFamily: GoogleFonts.manrope().fontFamily,
            fontSize: 14,
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant CustomAppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initialProtocol != widget.initialProtocol) {
      selectedProtocol = widget.initialProtocol;
    }
  }

  @override
  void initState() {
    super.initState();
    selectedProtocol = widget.initialProtocol;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          HugeIcon(
            icon: HugeIconsStrokeRounded.serverStack01,
            size: 18,
            color: Colors.grey[600],
          ),
          SizedBox(width: 8),
          OverlayPortal(
            controller: protocolOverlayController,
            overlayChildBuilder: (context) {
              return CompositedTransformFollower(
                link: protocolLayerLink,
                targetAnchor: Alignment.bottomLeft,
                followerAnchor: Alignment.topLeft,
                offset: const Offset(0, 4),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    color: Colors.white,
                    elevation: 3,
                    borderRadius: BorderRadius.circular(5),
                    clipBehavior: Clip.antiAlias,
                    child: SizedBox(
                      width: 88,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildProtocolOption('http://'),
                          _buildProtocolOption('https://'),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
            child: CompositedTransformTarget(
              link: protocolLayerLink,

              child: GestureDetector(
                onTap: () {
                  protocolOverlayController.toggle();
                },

                child: SizedBox(
                  width: 75,
                  height: 52,

                  child: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            selectedProtocol,
                            style: TextStyle(
                              fontFamily: GoogleFonts.manrope().fontFamily,
                              fontSize: 14,
                              color: Colors.black,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.grey.shade700,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          Container(
            height: 35,
            width: 1,
            color: Colors.grey.shade500,
            margin: const EdgeInsets.symmetric(horizontal: 10),
          ),

          Expanded(
            child: TextFormField(
              cursorColor: Colors.black,
              controller: widget.controller,
              validator: widget.validator,
              onChanged: widget.onChanged,
              focusNode: widget.focusNode,
              keyboardType: TextInputType.url,
              textAlignVertical: TextAlignVertical.center,
              style: TextStyle(
                fontFamily: GoogleFonts.manrope().fontFamily,
                fontSize: 14,
                color: Colors.black,
                fontWeight: FontWeight.w400,
              ),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: TextStyle(
                  fontFamily: GoogleFonts.manrope().fontFamily,
                  fontSize: 14,
                  color: Colors.grey.shade500,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isDense: true,

                suffixIcon: widget.isLoading
                    ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    height: 15,
                    width: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 1,
                      color: Colors.black,
                    ),
                  ),
                )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
