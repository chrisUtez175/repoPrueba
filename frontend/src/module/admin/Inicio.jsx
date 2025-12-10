import React from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Building2,
  Users,
  AlertCircle,
  ClipboardPlus,
  Eye,
  Search,
  Clock
} from 'lucide-react';

const Inicio = () => {
  const navigate = useNavigate();

  const stats = {
    habitaciones: {
      total: 45,
      disponibles: 11,
      enUso: 14,
      bloqueadas: 9,
      enLimpieza: 11
    },
    personal: {
      total: 5,
      activas: 4,
      inactivas: 1
    },
    tareas: {
      total: 1,
      completadas: 0,
      pendientes: 1,
      tasaCompletitud: '0%'
    },
    incidencias: {
      total: 0,
      nuevas: 0,
      enRevision: 0,
      resueltas: 0
    }
  };

  const asignacionesPendientes = [
    {
      id: 1,
      habitacion: '104',
      camarera: 'Carmen Rodríguez',
      hora: '09:00',
      tipo: 'limpieza',
      estado: 'pendiente'
    }
  ];

  const StatCard = ({ title, data, icon: Icon, color, borderColor }) => (
    <div className="bg-white rounded-2xl shadow-md border-l-4 overflow-hidden" style={{ borderLeftColor: borderColor }}>
      <div className="p-5">
        <div className="flex items-start justify-between mb-4">
          <div className="flex-1">
            <div className="flex items-center gap-3 mb-1">
              <div className="w-8 h-8 rounded-xl flex items-center justify-center">
                <Icon className="w-6 h-6" style={{ color: borderColor }} />
              </div>
              <h3 className="text-base font-bold text-gray-800">{title}</h3>
            </div>
          </div>
        </div>
        <div className="space-y-2.5 pl-1">
          {Object.entries(data).map(([key, value]) => (
            <div key={key} className="flex justify-between items-center">
              <span className="text-sm text-gray-600 capitalize">
                {key === 'enUso' ? 'En Uso' :
                  key === 'enLimpieza' ? 'En Limpieza' :
                    key === 'tasaCompletitud' ? 'Tasa Completitud' :
                      key.charAt(0).toUpperCase() + key.slice(1)}
              </span>
              <span className={`text-base font-bold ${key === 'disponibles' ? 'text-green-600' :
                key === 'enUso' ? 'text-blue-600' :
                  key === 'bloqueadas' ? 'text-red-600' :
                    key === 'enLimpieza' ? 'text-yellow-600' :
                      key === 'activas' ? 'text-green-600' :
                        key === 'inactivas' ? 'text-gray-500' :
                          key === 'nuevas' ? 'text-orange-600' :
                            key === 'enRevision' ? 'text-orange-600' :
                              key === 'resueltas' ? 'text-green-600' :
                                'text-gray-900'
                }`}>
                {value}
              </span>
            </div>
          ))}
        </div>
      </div>
    </div>
  );

  const QuickActionButton = ({ icon: Icon, label, sublabel, onClick, iconColor }) => (
    <button
      onClick={onClick}
      className="flex flex-col items-center justify-center bg-white rounded-2xl p-5 shadow-md border border-gray-100 hover:shadow-lg hover:-translate-y-1 transition-all duration-200"
    >
      <div className="w-8 h-8 rounded-2xl flex items-center justify-center mb-3 shadow-sm">
        <Icon className="w-7 h-7" style={{ color: iconColor }} />
      </div>
      <span className="text-sm font-bold text-gray-900">{label}</span>
      <span className="text-xs text-gray-500 mt-1">{sublabel}</span>
    </button>
  );

  return (
    <div className="p-4 space-y-6">
      {/* Título */}
      <div>
        <h2 className="text-xl font-bold text-gray-900">Estadísticas Generales</h2>
        <p className="text-sm text-gray-500 mt-1">Resumen del día de hoy</p>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 gap-4">
        <StatCard
          title="Total Habitaciones"
          data={{
            total: stats.habitaciones.total,
            disponibles: stats.habitaciones.disponibles,
            enUso: stats.habitaciones.enUso,
            bloqueadas: stats.habitaciones.bloqueadas,
            enLimpieza: stats.habitaciones.enLimpieza
          }}
          icon={Building2}
          color="#2563eb"
          borderColor="#2563eb"
        />

        <StatCard
          title="Personal"
          data={{
            total: stats.personal.total,
            activas: stats.personal.activas,
            inactivas: stats.personal.inactivas
          }}
          icon={Users}
          color="bg-green-600"
          borderColor="#16a34a"
        />

        <StatCard
          title="Tareas Hoy"
          data={{
            total: stats.tareas.total,
            completadas: stats.tareas.completadas,
            pendientes: stats.tareas.pendientes,
            tasaCompletitud: stats.tareas.tasaCompletitud
          }}
          icon={ClipboardPlus}
          color="bg-purple-600"
          borderColor="#9333ea"
        />

        <StatCard
          title="Incidencias"
          data={{
            total: stats.incidencias.total,
            nuevas: stats.incidencias.nuevas,
            enRevision: stats.incidencias.enRevision,
            resueltas: stats.incidencias.resueltas
          }}
          icon={AlertCircle}
          color="bg-red-600"
          borderColor="#ea0c0cff"
        />
      </div>

      {/* Acciones Rápidas */}
      <div>
        <h3 className="text-lg font-bold text-gray-900 mb-4">Acciones Rápidas</h3>
        <div className="grid grid-cols-3 gap-3">
          <QuickActionButton
            icon={ClipboardPlus}
            label="Nueva"
            sublabel="Asignación"
            onClick={() => navigate('/admin/mobile/asignar')}
            iconColor="#9333ea"
          />
          <QuickActionButton
            icon={Building2}
            label="Ver"
            sublabel="Habitaciones"
            onClick={() => navigate('/admin/mobile/habitaciones')}
            iconColor="#2563eb"
          />
          <QuickActionButton
            icon={AlertCircle}
            label="Ver"
            sublabel="Incidencias"
            onClick={() => navigate('/admin/mobile/incidencias')}
            iconColor="#dc2626"
          />
        </div>
      </div>

      {/* Asignaciones Pendientes Hoy */}
      <div>
        <h3 className="text-lg font-bold text-gray-900 mb-4">Asignaciones Pendientes Hoy</h3>
        <div className="space-y-3">
          {asignacionesPendientes.map((asignacion) => (
            <div key={asignacion.id} className="bg-white rounded-2xl shadow-md border-l-4 border-yellow-500 overflow-hidden hover:shadow-lg transition-shadow">
              <div className="p-4">
                <div className="flex items-start gap-4">
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center gap-2 mb-2">
                      <h4 className="text-base font-bold text-gray-900">
                        Habitación {asignacion.habitacion}
                      </h4>
                      <span className="px-2.5 py-1 bg-yellow-100 text-yellow-700 text-xs font-semibold rounded-full">
                        {asignacion.estado.toUpperCase()}
                      </span>
                    </div>
                    <div className="space-y-1.5">
                      <div className="flex items-center gap-2">
                        <Users className="w-4 h-4 text-gray-400" />
                        <p className="text-sm text-gray-700 font-medium">
                          {asignacion.camarera}
                        </p>
                      </div>
                      <div className="flex items-center gap-3 text-xs text-gray-500">
                        <span className="flex items-center gap-1">
                          <Clock className="w-3.5 h-3.5" />
                          <span>{asignacion.hora}</span>
                        </span>
                        <span className="text-gray-300">•</span>
                        <span className="capitalize font-medium">{asignacion.tipo}</span>
                      </div>
                    </div>
                  </div>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
};

export default Inicio;
