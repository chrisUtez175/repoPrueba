import { CleaningService } from '../config/http-gateway';
import pouchDBService from './pouchdb-service';
import networkStatus from './network-status';
import syncService from './sync-service';

/**
 * Wrapper del CleaningService que maneja automáticamente modo offline
 */
export const OfflineCleaningService = {
  /**
   * Registra una limpieza (online o en cola offline)
   * @param {Object} cleaningData - { roomId, notes? }
   * @returns {Promise<Object>} { data, error, isQueued }
   */
  async registerCleaning(cleaningData) {
    const isOnline = networkStatus.getIsOnline();

    if (isOnline) {
      try {
        const result = await CleaningService.registerCleaning(cleaningData);

        // Si fue exitoso, actualizar caché de habitaciones
        if (!result.error) {
          await syncService.syncRoomsFromServer();
        }

        return { ...result, isQueued: false };
      } catch (error) {
        console.warn('[OfflineCleaningService] Error en servidor, guardando en cola...', error);
        // Si falla, guardar en cola
        await pouchDBService.queueCleaning(cleaningData);
        return {
          data: { message: 'Limpieza guardada en cola para sincronización' },
          error: null,
          isQueued: true,
          warning: 'Guardado localmente. Se sincronizará cuando haya conexión.'
        };
      }
    } else {
      // Modo offline: guardar en cola
      console.log('[OfflineCleaningService] Modo offline, agregando a cola');
      await pouchDBService.queueCleaning(cleaningData);

      return {
        data: { message: 'Limpieza guardada en cola para sincronización' },
        error: null,
        isQueued: true,
        offlineMode: true
      };
    }
  },

  /**
   * Obtiene el estado de la cola de sincronización
   * @returns {Promise<Object>}
   */
  async getPendingSyncStatus() {
    const pendingCleanings = await pouchDBService.getPendingCleanings();
    return {
      count: pendingCleanings.length,
      items: pendingCleanings
    };
  },

  // Re-exportar métodos que no necesitan funcionalidad offline
  getCleaningsByRoom: CleaningService.getCleaningsByRoom,
  getCleaningsByUser: CleaningService.getCleaningsByUser,
  getCleaningsByDateRange: CleaningService.getCleaningsByDateRange,
  getPendingSyncCleanings: CleaningService.getPendingSyncCleanings
};
