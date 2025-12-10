import React, { useState, useEffect } from 'react';
import { WifiOff, Wifi } from 'lucide-react';
import networkStatus from '../services/network-status';

const NetworkStatus = () => {
  const [isOnline, setIsOnline] = useState(networkStatus.getIsOnline());
  const [showBanner, setShowBanner] = useState(false);

  useEffect(() => {
    // Suscribirse a cambios de conexión
    const unsubscribeNetwork = networkStatus.onStatusChange((online) => {
      setIsOnline(online);
      setShowBanner(true);

      // Ocultar banner después de 3 segundos solo si está Online
      if (online) {
        setTimeout(() => setShowBanner(false), 3000);
      }
    });

    return () => {
      unsubscribeNetwork();
    };
  }, []);

  return (
    <>
      {/* Banner de cambio de estado */}
      {showBanner && (
        <div
          className={`fixed top-0 left-0 right-0 z-50 transition-all duration-500 ${
            showBanner ? 'translate-y-0' : '-translate-y-full'
          }`}
        >
          <div
            className={`px-1 py-1 text-sm font-medium text-white ${
              isOnline ? 'bg-green-600' : 'bg-red-600'
            }`}
          >
            <div className="flex items-center justify-center gap-2">
              {isOnline ? (
                <>
                  <Wifi className="w-4 h-4" />
                  <span>Conexión restaurada</span>
                </>
              ) : (
                <>
                  <WifiOff className="w-4 h-4" />
                  <span>Sin Conexión a Internet</span>
                </>
              )}
            </div>
          </div>
        </div>
      )}
    </>
  );
};

export default NetworkStatus;
