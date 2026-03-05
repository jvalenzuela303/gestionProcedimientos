import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Represents a clinical center the doctor is affiliated with.
class ClinicalCenter {
  final String id;
  final String name;
  final String city;

  const ClinicalCenter({
    required this.id,
    required this.name,
    required this.city,
  });
}

/// A compact dropdown widget for doctors affiliated with multiple clinical centers.
///
/// The selected center ID is persisted in [FlutterSecureStorage] under the key
/// 'selected_center_id' so it survives app restarts.
///
/// Usage:
/// ```dart
/// MultiCenterSelector(
///   centers: doctorCenters,
///   onCenterSelected: (center) => context.read<DoctorBloc>().add(
///     CenterSelected(centerId: center.id),
///   ),
/// )
/// ```
class MultiCenterSelector extends StatefulWidget {
  final List<ClinicalCenter> centers;
  final void Function(ClinicalCenter selected) onCenterSelected;

  /// Pre-selected center ID. If null, the first center is selected.
  final String? initialCenterId;

  const MultiCenterSelector({
    super.key,
    required this.centers,
    required this.onCenterSelected,
    this.initialCenterId,
  });

  @override
  State<MultiCenterSelector> createState() => _MultiCenterSelectorState();
}

class _MultiCenterSelectorState extends State<MultiCenterSelector> {
  static const String _storageKey = 'selected_center_id';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  ClinicalCenter? _selectedCenter;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPersistedSelection();
  }

  Future<void> _loadPersistedSelection() async {
    if (widget.centers.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    String? persistedId = widget.initialCenterId;
    persistedId ??= await _storage.read(key: _storageKey);

    ClinicalCenter selected;
    if (persistedId != null) {
      selected = widget.centers.firstWhere(
        (c) => c.id == persistedId,
        orElse: () => widget.centers.first,
      );
    } else {
      selected = widget.centers.first;
    }

    setState(() {
      _selectedCenter = selected;
      _isLoading = false;
    });

    // Notify parent of initial selection.
    widget.onCenterSelected(selected);
  }

  Future<void> _onSelect(ClinicalCenter center) async {
    setState(() => _selectedCenter = center);
    await _storage.write(key: _storageKey, value: center.id);
    widget.onCenterSelected(center);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || widget.centers.isEmpty) {
      return const SizedBox(
        height: 44,
        width: 200,
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF6366F1),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ClinicalCenter>(
          value: _selectedCenter,
          isExpanded: true,
          dropdownColor: const Color(0xFF1E293B),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF6366F1),
            size: 20,
          ),
          selectedItemBuilder: (context) {
            return widget.centers.map((center) {
              return Row(
                children: [
                  const Icon(
                    Icons.local_hospital_outlined,
                    color: Color(0xFF6366F1),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      center.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              );
            }).toList();
          },
          items: widget.centers.map((center) {
            final isSelected = center.id == _selectedCenter?.id;
            return DropdownMenuItem<ClinicalCenter>(
              value: center,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF6366F1).withValues(alpha: 0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      center.name,
                      style: TextStyle(
                        color: isSelected
                            ? const Color(0xFF818CF8)
                            : Colors.white,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      center.city,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontFamily: 'Inter',
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
          onChanged: (center) {
            if (center != null) _onSelect(center);
          },
        ),
      ),
    );
  }
}
