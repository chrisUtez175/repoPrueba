package utez.edu.mx.backend.hotel.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import utez.edu.mx.backend.hotel.dto.RoomRequest;
import utez.edu.mx.backend.hotel.dto.RoomResponse;
import utez.edu.mx.backend.hotel.dto.UpdateRoomStatusRequest;
import utez.edu.mx.backend.hotel.model.HotelSettings;
import utez.edu.mx.backend.hotel.model.Room;
import utez.edu.mx.backend.hotel.repository.HotelSettingsRepository;
import utez.edu.mx.backend.hotel.repository.RoomAssignmentRepository;
import utez.edu.mx.backend.hotel.repository.RoomRepository;

import java.time.Instant;
import java.time.LocalTime;
import java.util.List;

@Service
@RequiredArgsConstructor
public class RoomService {
    private final RoomRepository roomRepository;
    private final RoomAssignmentRepository roomAssignmentRepository;
    private final HotelSettingsRepository hotelSettingsRepository;

    @Transactional(readOnly = true)
    public List<RoomResponse> getAllRooms() {
        return roomRepository.findAll()
                .stream()
                .map(RoomResponse::fromEntity)
                .toList();
    }

    @Transactional(readOnly = true)
    public RoomResponse getRoomById(Long id) {
        Room room = roomRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Habitación no encontrada"));
        return RoomResponse.fromEntity(room);
    }

    @Transactional
    public RoomResponse createRoom(RoomRequest request) {
        LocalTime defaultCleaningTime = hotelSettingsRepository.findAll()
                .stream()
                .findFirst()
                .map(HotelSettings::getCleaningStartTime)
                .orElse(LocalTime.of(14, 0));

        LocalTime cleaningTime = request.scheduledCleaningTime() != null
                ? request.scheduledCleaningTime()
                : defaultCleaningTime;

        Room room = Room.builder()
                .roomNumber(request.roomNumber())
                .floor(request.floor())
                .barcodeValue(request.barcodeValue())
                .scheduledCleaningTime(cleaningTime)
                .notes(request.notes())
                .currentStatus(Room.RoomStatus.LIMPIA)
                .lastStatusChange(Instant.now())
                .build();

        Room savedRoom = roomRepository.save(room);
        return RoomResponse.fromEntity(savedRoom);
    }

    @Transactional
    public RoomResponse updateRoom(Long id, RoomRequest request) {
        Room room = roomRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Habitación no encontrada"));

        room.setRoomNumber(request.roomNumber());
        room.setFloor(request.floor());
        room.setBarcodeValue(request.barcodeValue());
        room.setScheduledCleaningTime(request.scheduledCleaningTime());
        room.setNotes(request.notes());

        Room updatedRoom = roomRepository.save(room);
        return RoomResponse.fromEntity(updatedRoom);
    }

    @Transactional
    public void deleteRoom(Long id) {
        if (!roomRepository.existsById(id)) {
            throw new IllegalArgumentException("Habitación no encontrada");
        }
        roomRepository.deleteById(id);
    }

    @Transactional
    public RoomResponse updateRoomStatus(Long id, UpdateRoomStatusRequest request) {
        Room room = roomRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Habitación no encontrada"));

        room.setCurrentStatus(request.status());
        room.setLastStatusChange(Instant.now());

        Room updatedRoom = roomRepository.save(room);

        // Si la habitación se marca como LIMPIA, desactivar automáticamente sus asignaciones activas
        if (request.status() == Room.RoomStatus.LIMPIA) {
            roomAssignmentRepository.findByRoomIdAndActiveTrue(id)
                    .forEach(assignment -> {
                        assignment.setActive(false);
                        roomAssignmentRepository.save(assignment);
                    });
        }

        return RoomResponse.fromEntity(updatedRoom);
    }

    @Transactional(readOnly = true)
    public List<RoomResponse> getRoomsByStatus(Room.RoomStatus status) {
        return roomRepository.findByCurrentStatus(status)
                .stream()
                .map(RoomResponse::fromEntity)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<RoomResponse> getRoomsByFloor(String floor) {
        return roomRepository.findByFloor(floor)
                .stream()
                .map(RoomResponse::fromEntity)
                .toList();
    }
}
