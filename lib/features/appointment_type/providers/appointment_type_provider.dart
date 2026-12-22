import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/unique_slot_model.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/weekly_slot_model.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_type_model.dart';
import 'package:odoo_rpc/odoo_rpc.dart';

import '../services/appointment_type_service.dart';

class AppointmentTypeProvider extends ChangeNotifier {
  final AppointmentTypeService _service = AppointmentTypeService();

  List<AppointmentTypeModel> _appointmentTypes = [];

  bool _isLoading = false;
  String? _error;

  List<AppointmentTypeModel> get appointmentTypes => _appointmentTypes;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Map<int, String> _staffNames = {};

  Map<int, String> get staffNames => _staffNames;

  List<Map<String, dynamic>> _availableStaff = [];

  List<Map<String, dynamic>> get availableStaff => _availableStaff;

  bool _isLoadingStaff = false;

  bool get isLoadingStaff => _isLoadingStaff;

  List<Map<String, dynamic>> _availableResources = [];

  List<Map<String, dynamic>> get availableResources => _availableResources;

  bool _isLoadingResources = false;

  bool get isLoadingResources => _isLoadingResources;

  Map<int, int> _todayBookingCounts = {};

  Map<int, int> get todayBookingCounts => _todayBookingCounts;

  bool _isCreating = false;

  bool get isCreating => _isCreating;

  List<Map<String, String>> _timezones = [];

  List<Map<String, String>> get timezones => _timezones;

  bool _isLoadingTimezones = false;

  bool get isLoadingTimezones => _isLoadingTimezones;

  Map<String, dynamic> _appointmentTemplates = {};

  Map<String, dynamic> get appointmentTemplates => _appointmentTemplates;

  bool _isLoadingTemplates = false;

  bool get isLoadingTemplates => _isLoadingTemplates;

  String? _selectedTemplateKey;

  String? get selectedTemplateKey => _selectedTemplateKey;

  bool _isSettingUpTemplate = false;

  bool get isSettingUpTemplate => _isSettingUpTemplate;

  int? _createdAppointmentTypeId;

  int? get createdAppointmentTypeId => _createdAppointmentTypeId;

  Map<String, dynamic>? _selectedAppointmentType;

  Map<String, dynamic>? get selectedAppointmentType => _selectedAppointmentType;

  bool _isUpdatingAppointmentType = false;

  bool get isUpdatingAppointmentType => _isUpdatingAppointmentType;

  Future<void> fetchAppointmentTypes({required OdooClient client}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _service.fetchAppointmentTypes(client: client);

      _appointmentTypes = result
          .map((item) => AppointmentTypeModel.fromJson(item))
          .toList();

      // Collect unique staff IDs.
      final staffIds = _appointmentTypes
          .expand((type) => type.staffIds)
          .toSet()
          .toList();

      // Fetch staff details.
      final staffResult = await _service.fetchStaffUsers(
        client: client,
        staffIds: staffIds,
      );

      _staffNames = {
        for (final staff in staffResult)
          staff['id'] as int: staff['name']?.toString() ?? '',
      };

      final now = DateTime.now();

      final startDate = DateTime(now.year, now.month, now.day);
      final endDate = startDate.add(const Duration(days: 1));

      _todayBookingCounts = await _service.fetchTodayBookingCounts(
        client: client,
        appointmentTypeIds: _appointmentTypes.map((type) => type.id).toList(),
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      _error = e.toString();
      debugPrint('Appointment type provider error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<UniqueSlotModel>> fetchUniqueSlots({
    required OdooClient client,
    required List<int> slotIds,
  }) async {
    try {
      return await _service.fetchUniqueSlots(
        client: client,
        slotIds: slotIds,
      );
    } catch (e) {
      _error = e.toString();
      debugPrint('Fetch unique slots provider error: $e');
      return [];
    }
  }

  Future<List<WeeklySlotModel>> fetchWeeklySlots({
    required OdooClient client,
    required List<int> slotIds,
  }) async {
    try {
      return await _service.fetchWeeklySlots(
        client: client,
        slotIds: slotIds,
      );
    } catch (e) {
      _error = e.toString();
      debugPrint('Fetch weekly slots provider error: $e');
      return [];
    }
  }

  Future<bool> updateUniqueSlot({
    required OdooClient client,
    required int slotId,
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      String formatOdooDate(DateTime date) {
        return date.toUtc().toIso8601String().replaceFirst('T', ' ').substring(0, 19);
      }

      final result = await client.callKw({
        'model': 'appointment.slot',
        'method': 'write',
        'args': [
          [slotId],
          {
            'start_datetime': formatOdooDate(start),
            'end_datetime': formatOdooDate(end),
          },
        ],
        'kwargs': {},
      });

      return result == true;
    } catch (e) {
      debugPrint('UPDATE UNIQUE SLOT ERROR: $e');
      rethrow;
    }
  }

  Future<bool> deleteUniqueSlots({
    required OdooClient client,
    required List<int> slotIds,
  }) async {
    if (slotIds.isEmpty) return true;

    try {
      final result = await client.callKw({
        'model': 'appointment.slot',
        'method': 'unlink',
        'args': [slotIds],
        'kwargs': {},
      });

      return result == true;
    } catch (e) {
      debugPrint('DELETE UNIQUE SLOTS ERROR: $e');
      rethrow;
    }
  }

  Future<void> syncUniqueSlots({
    required OdooClient client,
    required int appointmentTypeId,
    required List<UniqueSlotModel> initialSlots,
    required List<UniqueSlotModel> updatedSlots,
    required bool isFlexible,
  }) async {
    try {
      // When switching to Weekly, remove all previous custom slots.
      if (!isFlexible) {
        final oldIds = initialSlots
            .where((slot) => slot.id != null)
            .map((slot) => slot.id!)
            .toList();

        if (oldIds.isNotEmpty) {
          await _service.deleteUniqueSlots(
            client: client,
            slotIds: oldIds,
          );
        }

        return;
      }

      // Identify existing slots that were removed.
      final updatedIds = updatedSlots
          .where((slot) => slot.id != null)
          .map((slot) => slot.id!)
          .toSet();

      final removedIds = initialSlots
          .where(
            (slot) =>
        slot.id != null &&
            !updatedIds.contains(slot.id),
      )
          .map((slot) => slot.id!)
          .toList();

      // Delete removed slots.
      if (removedIds.isNotEmpty) {
        await _service.deleteUniqueSlots(
          client: client,
          slotIds: removedIds,
        );
      }

      // Update existing slots or create new ones.
      for (final slot in updatedSlots) {
        if (slot.id == null) {
          await _service.createUniqueSlot(
            client: client,
            appointmentTypeId: appointmentTypeId,
            slot: slot,
          );
          continue;
        }

        final original = initialSlots.firstWhere(
              (oldSlot) => oldSlot.id == slot.id,
        );

        final hasChanged =
            !original.start.isAtSameMomentAs(slot.start) ||
                !original.end.isAtSameMomentAs(slot.end);

        if (hasChanged) {
          await _service.updateUniqueSlot(
            client: client,
            slotId: slot.id!,
            slot: slot,
          );
        }
      }

      debugPrint('CUSTOM SLOTS SYNCHRONIZED SUCCESSFULLY');
    } catch (e) {
      debugPrint('SYNC UNIQUE SLOTS ERROR: $e');
      rethrow;
    }
  }

  Future<void> fetchAvailableStaff({required OdooClient client}) async {
    _isLoadingStaff = true;
    _error = null;
    notifyListeners();

    try {
      _availableStaff = await _service.fetchAvailableStaffUsers(client: client);

      debugPrint('AVAILABLE STAFF: $_availableStaff');
    } catch (e) {
      _error = e.toString();
      _availableStaff = [];

      debugPrint('Fetch available staff provider error: $e');
    } finally {
      _isLoadingStaff = false;
      notifyListeners();
    }
  }

  Future<void> fetchAppointmentResources({required OdooClient client}) async {
    _isLoadingResources = true;
    _error = null;
    notifyListeners();

    try {
      _availableResources = await _service.fetchAppointmentResources(
        client: client,
      );

      debugPrint('AVAILABLE RESOURCES: $_availableResources');
    } catch (e) {
      _error = e.toString();
      _availableResources = [];

      debugPrint('Fetch resources provider error: $e');
    } finally {
      _isLoadingResources = false;
      notifyListeners();
    }
  }

  Future<void> fetchTimezones({required OdooClient client}) async {
    _isLoadingTimezones = true;
    notifyListeners();

    try {
      _timezones = await _service.fetchTimezones(client: client);
    } catch (e) {
      debugPrint('Timezone provider error: $e');
      _timezones = [];
    } finally {
      _isLoadingTimezones = false;
      notifyListeners();
    }
  }

  Future<void> fetchAppointmentTemplates({required OdooClient client}) async {
    _isLoadingTemplates = true;
    notifyListeners();

    try {
      _appointmentTemplates = await _service.fetchAppointmentTemplates(
        client: client,
      );

      debugPrint('APPOINTMENT TEMPLATES: $_appointmentTemplates');
    } catch (e) {
      debugPrint('Fetch appointment templates error: $e');
      _appointmentTemplates = {};
    } finally {
      _isLoadingTemplates = false;
      notifyListeners();
    }
  }

  void selectTemplate(String? templateKey) {
    _selectedTemplateKey = templateKey;
    notifyListeners();
  }

  void clearSelectedTemplate() {
    _selectedTemplateKey = null;
    notifyListeners();
  }

  Future<dynamic> setupAppointmentTemplate({
    required OdooClient client,
    required String templateKey,
  }) async {
    _isSettingUpTemplate = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _service.setupAppointmentTemplate(
        client: client,
        templateKey: templateKey,
      );

      debugPrint('SETUP TEMPLATE RESULT: $result');

      return result;
    } catch (e) {
      _error = e.toString();
      debugPrint('Setup appointment template provider error: $e');
      return null;
    } finally {
      _isSettingUpTemplate = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> applyAppointmentTemplate({
    required OdooClient client,
    required String templateKey,
  }) async {
    _isSettingUpTemplate = true;
    _error = null;
    notifyListeners();

    try {
      // Apply selected template in Odoo.
      final action = await _service.setupAppointmentTemplate(
        client: client,
        templateKey: templateKey,
      );

      if (action is! Map) {
        throw Exception('Invalid response from Odoo.');
      }

      // Get created appointment type ID.
      final appointmentTypeId = int.tryParse(
        action['res_id']?.toString() ?? '',
      );

      if (appointmentTypeId == null || appointmentTypeId <= 0) {
        throw Exception('Appointment type ID not found in Odoo response.');
      }

      debugPrint('CREATED PRESET ID: $appointmentTypeId');

      // Fetch complete appointment type configuration.
      final record = await _service.fetchAppointmentTypeById(
        client: client,
        appointmentTypeId: appointmentTypeId,
      );

      if (record == null) {
        throw Exception('Could not fetch the created appointment type.');
      }

      _createdAppointmentTypeId = appointmentTypeId;
      _selectedAppointmentType = record;
      _selectedTemplateKey = templateKey;

      debugPrint('PRESET APPOINTMENT RECORD: $record');

      return record;
    } catch (e) {
      _error = e.toString();
      debugPrint('Apply appointment template error: $e');
      return null;
    } finally {
      _isSettingUpTemplate = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> fetchAppointmentTypeById({
    required OdooClient client,
    required int appointmentTypeId,
  }) async {
    try {
      final record = await _service.fetchAppointmentTypeById(
        client: client,
        appointmentTypeId: appointmentTypeId,
      );

      _selectedAppointmentType = record;
      _createdAppointmentTypeId = appointmentTypeId;

      notifyListeners();

      return record;
    } catch (e) {
      _error = e.toString();
      debugPrint('Fetch appointment type by ID error: $e');
      return null;
    }
  }

  Future<bool> updateAppointmentType({
    required OdooClient client,
    required Map<String, dynamic> values,
  }) async {
    final appointmentTypeId = _createdAppointmentTypeId;

    if (appointmentTypeId == null) {
      _error = 'No preset appointment type selected.';
      notifyListeners();
      return false;
    }

    _isUpdatingAppointmentType = true;
    _error = null;
    notifyListeners();

    try {
      final success = await _service.updateAppointmentType(
        client: client,
        appointmentTypeId: appointmentTypeId,
        values: values,
      );

      if (success) {
        // Refresh the saved record.
        final updatedRecord = await _service.fetchAppointmentTypeById(
          client: client,
          appointmentTypeId: appointmentTypeId,
        );

        _selectedAppointmentType = updatedRecord;

        debugPrint('APPOINTMENT TYPE UPDATED: $updatedRecord');
      }

      return success;
    } catch (e) {
      _error = e.toString();
      debugPrint('Update appointment type provider error: $e');
      return false;
    } finally {
      _isUpdatingAppointmentType = false;
      notifyListeners();
    }
  }

  Future<void> createUniqueSlot({
    required OdooClient client,
    required int appointmentTypeId,
    required UniqueSlotModel slot,
  }) async {
    await _service.createUniqueSlot(
      client: client,
      appointmentTypeId: appointmentTypeId,
      slot: slot,
    );
  }

  Future<void> saveUniqueSlots({
    required OdooClient client,
    required int appointmentTypeId,
    required List<UniqueSlotModel> slots,
  }) async {
    try {
      for (final slot in slots) {
        await createUniqueSlot(
          appointmentTypeId: appointmentTypeId,
          slot: slot, client: client,
        );
      }

      debugPrint('ALL UNIQUE SLOTS SAVED SUCCESSFULLY');
    } catch (e) {
      debugPrint('Error saving unique slots: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> actionEditCustomSlots({
    required OdooClient client,
  }) async {
    final appointmentTypeId = _createdAppointmentTypeId;

    if (appointmentTypeId == null) {
      throw Exception('Please select an appointment type first.');
    }

    return await _service.actionEditCustomSlots(
      client: client,
      appointmentTypeId: appointmentTypeId,
    );
  }

  void clearPresetState() {
    _selectedTemplateKey = null;
    _createdAppointmentTypeId = null;
    _selectedAppointmentType = null;
    _error = null;
    notifyListeners();
  }
}
