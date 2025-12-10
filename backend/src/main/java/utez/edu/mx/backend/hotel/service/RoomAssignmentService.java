package utez.edu.mx.backend.hotel.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import utez.edu.mx.backend.User.model.User;
import utez.edu.mx.backend.User.model.UserRepository;
import utez.edu.mx.backend.hotel.dto.RoomAssignmentRequest;
import utez.edu.mx.backend.hotel.dto.RoomAssignmentResponse;
import utez.edu.mx.backend.hotel.model.Room;
import utez.edu.mx.backend.hotel.model.RoomAssignment;
import utez.edu.mx.backend.hotel.repository.RoomAssignmentRepository;
import utez.edu.mx.backend.hotel.repository.RoomRepository;
import utez.edu.mx.backend.notification.model.Notification;
import utez.edu.mx.backend.notification.service.NotificationService;

import java.util.List;

@Service
@RequiredArgsConstructor
public class RoomAssignmentService {
    private final RoomAssignmentRepository roomAssignmentRepository;
    private final RoomRepository roomRepository;
    private final UserRepository userRepository;
    private final NotificationService notificationService;

    @Transactional(readOnly = true)
    public List<RoomAssignmentResponse> getAllActiveAssignments() {
        return roomAssignmentRepository.findByActiveTrue()
                .stream()
                .filter(assignment -> assignment.getRoom().getCurrentStatus() != Room.RoomStatus.LIMPIA)
                .map(RoomAssignmentResponse::fromEntity)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<RoomAssignmentResponse> getAssignmentsByUserId(Long userId) {
        return roomAssignmentRepository.findByUserIdAndActiveTrue(userId)
                .stream()
                .filter(assignment -> assignment.getRoom().getCurrentStatus() != Room.RoomStatus.LIMPIA)
                .map(RoomAssignmentResponse::fromEntity)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<RoomAssignmentResponse> getAssignmentsByRoomId(Long roomId) {
        return roomAssignmentRepository.findByRoomIdAndActiveTrue(roomId)
                .stream()
                .map(RoomAssignmentResponse::fromEntity)
                .toList();
    }

    @Transactional
    public RoomAssignmentResponse createAssignment(RoomAssignmentRequest request) {
        Room room = roomRepository.findById(request.roomId())
                .orElseThrow(() -> new RuntimeException("Habitación no encontrada"));

        // Validar que la habitación no esté limpia (no tiene sentido asignar una tarea de limpieza a una habitación limpia)
        if (room.getCurrentStatus() == Room.RoomStatus.LIMPIA) {
            throw new RuntimeException("No se puede asignar una tarea a una habitación que ya está limpia");
        }

        User user = userRepository.findById(request.userId())
                .orElseThrow(() -> new RuntimeException("Usuario no encontrado"));

        RoomAssignment assignment = RoomAssignment.builder()
                .room(room)
                .user(user)
                .active(true)
                .build();

        assignment = roomAssignmentRepository.save(assignment);

        // Enviar notificación a la camarera asignada
        String notificationTitle = "Nueva asignación";
        String notificationBody = String.format("Se te ha asignado la habitación %s - Piso %s",
                room.getRoomNumber(), room.getFloor());
        notificationService.createAndSendNotification(
                user,
                notificationTitle,
                notificationBody,
                Notification.NotificationType.ASSIGNMENT
        );

        return RoomAssignmentResponse.fromEntity(assignment);
    }

    @Transactional
    public void deleteAssignment(Long id) {
        RoomAssignment assignment = roomAssignmentRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Asignación no encontrada"));

        assignment.setActive(false);
        roomAssignmentRepository.save(assignment);

        // Enviar notificación a la camarera cuando se elimina una asignación
        String notificationTitle = "Asignación cancelada";
        String notificationBody = String.format("Se ha cancelado tu asignación de la habitación %s - Piso %s",
                assignment.getRoom().getRoomNumber(), assignment.getRoom().getFloor());
        notificationService.createAndSendNotification(
                assignment.getUser(),
                notificationTitle,
                notificationBody,
                Notification.NotificationType.UNASSIGNMENT
        );
    }

    @Transactional
    public void deleteAssignmentPermanently(Long id) {
        roomAssignmentRepository.deleteById(id);
    }
}
