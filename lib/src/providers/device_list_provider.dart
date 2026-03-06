import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lanshare_pin/src/models/device_model.dart';

class DeviceListNotifier extends Notifier<List<DeviceModel>> {
  @override
  List<DeviceModel> build() {
    return [];
  }

  void addOrUpdateDevice(DeviceModel device) {
    if (state.any((d) => d.id == device.id)) {
      state = [
        for (final d in state)
          if (d.id == device.id) device else d
      ];
    } else {
      state = [...state, device];
    }
  }

  void removeDevice(String id) {
    state = state.where((d) => d.id != id).toList();
  }
}

final deviceListProvider = NotifierProvider<DeviceListNotifier, List<DeviceModel>>(DeviceListNotifier.new);
