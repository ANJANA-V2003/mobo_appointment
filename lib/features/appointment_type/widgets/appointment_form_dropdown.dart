import 'package:flutter/material.dart';

class AppointmentFormDropdown extends StatefulWidget {
  final String label;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  final bool enableSearch;
  final double? maxHeight;

  const AppointmentFormDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.enableSearch = false,
    this.maxHeight
  });

  @override
  State<AppointmentFormDropdown> createState() =>
      _AppointmentFormDropdownState();
}

class _AppointmentFormDropdownState
    extends State<AppointmentFormDropdown> {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _fieldKey = GlobalKey();
  final TextEditingController _searchController = TextEditingController();

  OverlayEntry? _overlayEntry;
  bool _isOpen = false;
  String _searchQuery = '';

  @override
  void didUpdateWidget(covariant AppointmentFormDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_isOpen) {
      _overlayEntry?.markNeedsBuild();
    }
  }

  void _toggleDropdown() {
    if (_isOpen) {
      _closeDropdown();
    } else {
      _openDropdown();
    }
  }

  void _openDropdown() {
    _searchController.clear();
    _searchQuery = '';

    final overlay = Overlay.of(context);

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) {
        final renderBox =
        _fieldKey.currentContext?.findRenderObject() as RenderBox?;

        if (renderBox == null) {
          return const SizedBox.shrink();
        }

        final fieldSize = renderBox.size;
        final fieldPosition = renderBox.localToGlobal(Offset.zero);
        final screenHeight = MediaQuery.of(overlayContext).size.height;

        final maxDropdownHeight = widget.maxHeight ?? 280.0;
        const gap = 5.0;

        final availableBelow =
            screenHeight - fieldPosition.dy - fieldSize.height - gap;
        final availableAbove = fieldPosition.dy - gap;

        final showBelow = availableBelow >= 150 ||
            availableBelow >= availableAbove;

        final dropdownHeight = (showBelow
            ? availableBelow
            : availableAbove)
            .clamp(0.0, maxDropdownHeight);

        final filteredOptions = widget.options.entries.where((entry) {
          if (!widget.enableSearch) return true;

          return entry.value
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());
        }).toList();

        final isDark =
            Theme.of(overlayContext).brightness == Brightness.dark;

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeDropdown,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor:
              showBelow ? Alignment.bottomLeft : Alignment.topLeft,
              followerAnchor:
              showBelow ? Alignment.topLeft : Alignment.bottomLeft,
              offset: Offset(0, showBelow ? gap : -gap),
              child: Material(
                elevation: 8,
                color: isDark ? Colors.grey.shade900 : Colors.white,
                borderRadius: BorderRadius.circular(8),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  width: fieldSize.width,
                  height: dropdownHeight,
                  child: Column(
                    children: [
                      if (widget.enableSearch)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: SizedBox(
                            height: 40,
                            child: TextField(
                              controller: _searchController,
                              autofocus: true,
                              onChanged: (value) {
                                _searchQuery = value;
                                _overlayEntry?.markNeedsBuild();
                              },
                              decoration: InputDecoration(
                                hintText: 'Search ${widget.label}...',
                                prefixIcon: const Icon(Icons.search, size: 19),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                                filled: true,
                                fillColor: isDark
                                    ? Colors.grey.shade800
                                    : Colors.grey.shade100,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(7),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Expanded(
                        child: filteredOptions.isEmpty
                            ? Center(
                          child: Text(
                            'No options found',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        )
                            : ListView.builder(
                          padding:
                          const EdgeInsets.symmetric(vertical: 4),
                          itemCount: filteredOptions.length,
                          itemBuilder: (context, index) {
                            final entry = filteredOptions[index];
                            final isSelected =
                                entry.key == widget.value;

                            return InkWell(
                              onTap: () {
                                widget.onChanged(entry.key);
                                _closeDropdown();
                              },
                              child: Container(
                                height: 44,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        entry.value,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(
                                        Icons.check,
                                        size: 18,
                                        color: Color(0xFFC03355),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    overlay.insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  void _closeDropdown() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _searchController.clear();
    _searchQuery = '';

    if (mounted) {
      setState(() => _isOpen = false);
    }
  }

  @override
  void dispose() {
    _overlayEntry?.remove();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 14,
              color: isDark
                  ? Colors.grey.shade400
                  : Colors.grey.shade600,
            ),
          ),
        ),
        CompositedTransformTarget(
          link: _layerLink,
          child: GestureDetector(
            key: _fieldKey,
            onTap: _toggleDropdown,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.grey.shade900
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.options[widget.value] ??
                          'Select an option',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: widget.options.containsKey(widget.value)
                            ? (isDark ? Colors.white : Colors.black87)
                            : Colors.grey,
                      ),
                    ),
                  ),
                  Icon(
                    _isOpen
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: isDark
                        ? Colors.grey.shade400
                        : Colors.grey.shade700,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}


