import 'connectivity_service.dart';
import 'sync_manager.dart';

class SyncWorker {
  final ConnectivityService _connectivity = ConnectivityService();
  final SyncManager _syncManager = SyncManager();

  void startMonitoring() {
    _connectivity.onConnectivityChanged.listen((hasConnection) {
      if (hasConnection) {
        print('✅ Red disponible. Sincronizando...');
        _syncManager.syncPending();
      } else {
        print('❌ Sin red. Cambios guardados localmente.');
      }
    });
  }
}
