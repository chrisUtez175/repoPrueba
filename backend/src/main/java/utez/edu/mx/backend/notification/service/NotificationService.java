package utez.edu.mx.backend.notification.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import utez.edu.mx.backend.User.model.User;
import utez.edu.mx.backend.notification.dto.NotificationDTO;
import utez.edu.mx.backend.notification.model.Notification;
import utez.edu.mx.backend.notification.repository.NotificationRepository;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
@RequiredArgsConstructor
public class NotificationService {

    private final NotificationRepository notificationRepository;
    private final FCMService fcmService;

    /**
     * Crea y envía una notificación a un usuario
     */
    @Transactional
    public void createAndSendNotification(User user, String title, String body, Notification.NotificationType type) {
        // Guardar notificación en la base de datos
        Notification notification = Notification.builder()
                .user(user)
                .title(title)
                .body(body)
                .type(type)
                .isRead(false)
                .build();
        notificationRepository.save(notification);

        // Enviar notificación push si el usuario tiene FCM token
        if (user.getFcmToken() != null && !user.getFcmToken().isEmpty()) {
            Map<String, String> data = new HashMap<>();
            data.put("type", type.name());
            data.put("notificationId", notification.getId().toString());

            fcmService.sendNotification(user.getFcmToken(), title, body, data);
        }
    }

    /**
     * Crea y envía notificaciones a múltiples usuarios
     */
    @Transactional
    public void createAndSendNotificationToMultiple(List<User> users, String title, String body, Notification.NotificationType type) {
        // Guardar notificaciones en la base de datos
        List<Notification> notifications = users.stream()
                .map(user -> Notification.builder()
                        .user(user)
                        .title(title)
                        .body(body)
                        .type(type)
                        .isRead(false)
                        .build())
                .toList();
        notificationRepository.saveAll(notifications);

        // Enviar notificaciones push
        List<String> fcmTokens = users.stream()
                .map(User::getFcmToken)
                .filter(token -> token != null && !token.isEmpty())
                .toList();

        if (!fcmTokens.isEmpty()) {
            Map<String, String> data = new HashMap<>();
            data.put("type", type.name());

            fcmService.sendNotificationToMultiple(fcmTokens, title, body, data);
        }
    }

    /**
     * Obtiene todas las notificaciones de un usuario
     */
    public List<NotificationDTO> getUserNotifications(User user) {
        return notificationRepository.findByUserOrderByCreatedAtDesc(user)
                .stream()
                .map(NotificationDTO::fromEntity)
                .toList();
    }

    /**
     * Obtiene las notificaciones no leídas de un usuario
     */
    public List<NotificationDTO> getUnreadNotifications(User user) {
        return notificationRepository.findByUserAndIsReadFalseOrderByCreatedAtDesc(user)
                .stream()
                .map(NotificationDTO::fromEntity)
                .toList();
    }

    /**
     * Marca una notificación como leída
     */
    @Transactional
    public void markAsRead(Long notificationId) {
        notificationRepository.findById(notificationId).ifPresent(notification -> {
            notification.setRead(true);
            notificationRepository.save(notification);
        });
    }

    /**
     * Marca todas las notificaciones de un usuario como leídas
     */
    @Transactional
    public void markAllAsRead(User user) {
        List<Notification> unreadNotifications = notificationRepository.findByUserAndIsReadFalseOrderByCreatedAtDesc(user);
        unreadNotifications.forEach(notification -> notification.setRead(true));
        notificationRepository.saveAll(unreadNotifications);
    }

    /**
     * Cuenta las notificaciones no leídas de un usuario
     */
    public long countUnreadNotifications(User user) {
        return notificationRepository.countByUserAndIsReadFalse(user);
    }

    /**
     * Elimina una notificación si pertenece al usuario
     */
    @Transactional
    public void deleteNotification(Long notificationId, User user) {
        notificationRepository.findById(notificationId).ifPresent(notification -> {
            // Verificar que la notificación pertenece al usuario
            if (notification.getUser().getId().equals(user.getId())) {
                notificationRepository.delete(notification);
            } else {
                throw new RuntimeException("No tienes permiso para eliminar esta notificación");
            }
        });
    }
}
