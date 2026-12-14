using LifeTag.Core.DTOs;
using LifeTag.Core.Entities;
using LifeTag.Core.Interfaces;
using LifeTag.Contracts.Responses;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace LifeTag.Service.Implementations
{
    public class EmergencyService : IEmergencyService
    {
        private readonly IEmergencyRepository _emergencyRepository;
        private readonly ITagRepository _tagRepository;
        private readonly INotificationService _notificationService;

        public EmergencyService(
            IEmergencyRepository emergencyRepository,
            ITagRepository tagRepository,
            INotificationService notificationService)
        {
            _emergencyRepository = emergencyRepository;
            _tagRepository = tagRepository;
            _notificationService = notificationService;
        }

        public async Task<ApiResponse<EmergencySessionDto>> TriggerEmergencyAsync(TriggerEmergencyDto dto)
        {
            var tag = await _tagRepository.GetByGuidAsync(dto.TagGuid);
            if (tag == null) return ApiResponse<EmergencySessionDto>.ErrorResponse("Tag not found.");

            // 1. Check for truly active sessions (Pending or Acknowledged but NOT expired/stale)
            var activeSession = await _emergencyRepository.GetActiveSessionByTagAsync(tag.Id);
            if (activeSession != null)
            {
                if (IsExpired(activeSession))
                {
                    activeSession.Status = "Expired";
                    await _emergencyRepository.UpdateSessionAsync(activeSession);
                    // Continue to create new session
                }
                else
                {
                    // It's a valid active session, return it
                    return ApiResponse<EmergencySessionDto>.SuccessResponse(MapToDto(activeSession), "Active session already exists.");
                }
            }

            // 2. Create new session
            var session = new EmergencySession
            {
                TagId = tag.Id,
                Latitude = dto.Latitude,
                Longitude = dto.Longitude,
                Status = "Pending",
                CreatedAt = DateTime.UtcNow
            };

            var createdSession = await _emergencyRepository.CreateSessionAsync(session);

            // 3. Trigger Notification if Guardian is linked
            if (tag.EmergencyGuardianId.HasValue)
            {
                var guardian = tag.EmergencyGuardian;
                if (guardian != null && !string.IsNullOrEmpty(guardian.FcmToken))
                {
                    await _notificationService.SendEmergencyAlertAsync(
                        guardian.FcmToken, 
                        createdSession.Id, 
                        tag.Guid, 
                        dto.Latitude, 
                        dto.Longitude);
                }
            }

            return ApiResponse<EmergencySessionDto>.SuccessResponse(MapToDto(createdSession), "Emergency triggered successfully.");
        }

        public async Task<ApiResponse<EmergencySessionDto>> AcknowledgeSessionAsync(AcknowledgeEmergencyDto dto)
        {
            var session = await _emergencyRepository.GetSessionAsync(dto.SessionId);
            if (session == null) return ApiResponse<EmergencySessionDto>.ErrorResponse("Session not found.");

            if (session.Status == "Closed" || session.Status == "Expired")
                return ApiResponse<EmergencySessionDto>.ErrorResponse($"Cannot acknowledge session in {session.Status} state.");

            if (session.Status == "Pending" && IsExpired(session))
            {
                session.Status = "Expired";
                await _emergencyRepository.UpdateSessionAsync(session);
                return ApiResponse<EmergencySessionDto>.ErrorResponse("Session has expired.");
            }

            session.Status = "Acknowledged";
            session.GuardianId = dto.GuardianId;
            session.AcknowledgedAt = DateTime.UtcNow;

            await _emergencyRepository.UpdateSessionAsync(session);

            return ApiResponse<EmergencySessionDto>.SuccessResponse(MapToDto(session), "Session acknowledged.");
        }

        public async Task<ApiResponse<bool>> CloseSessionAsync(CloseEmergencyDto dto)
        {
            var session = await _emergencyRepository.GetSessionAsync(dto.SessionId);
            if (session == null) return ApiResponse<bool>.ErrorResponse("Session not found.");

            if (session.GuardianId != dto.GuardianId)
                return ApiResponse<bool>.ErrorResponse("Unauthorized. Only the assigned guardian can close this session.");

            if (session.Status != "Acknowledged")
                return ApiResponse<bool>.ErrorResponse($"Cannot close session in {session.Status} state. Session must be Acknowledged.");

            session.Status = "Closed";
            await _emergencyRepository.UpdateSessionAsync(session);

            return ApiResponse<bool>.SuccessResponse(true, "Emergency session closed and archived.");
        }

        public async Task<ApiResponse<EmergencySessionDto>> GetSessionDetailsAsync(int sessionId)
        {
            var session = await _emergencyRepository.GetSessionAsync(sessionId);
            if (session == null) return ApiResponse<EmergencySessionDto>.ErrorResponse("Session not found.");

            if (session.Status == "Pending" && IsExpired(session))
            {
                session.Status = "Expired";
                await _emergencyRepository.UpdateSessionAsync(session);
            }

            return ApiResponse<EmergencySessionDto>.SuccessResponse(MapToDto(session));
        }

        public async Task<ApiResponse<EmergencySessionDto>> GetActiveSessionByGuardianAsync(int guardianId)
        {
            var session = await _emergencyRepository.GetActiveSessionByGuardianAsync(guardianId);
            if (session == null)
                return ApiResponse<EmergencySessionDto>.ErrorResponse("No active session found for this guardian.");

            // Check if acknowledged session has expired (1 hour)
            if (IsExpired(session))
            {
                session.Status = "Expired";
                await _emergencyRepository.UpdateSessionAsync(session);
                return ApiResponse<EmergencySessionDto>.ErrorResponse("Session has expired.");
            }

            return ApiResponse<EmergencySessionDto>.SuccessResponse(MapToDto(session));
        }

        // Offline mode: the guardian app polls this instead of receiving an FCM push.
        public async Task<ApiResponse<EmergencySessionDto>> GetPendingSessionForGuardianAsync(int guardianId)
        {
            var tag = await _tagRepository.GetByGuardianIdAsync(guardianId);
            if (tag == null) return ApiResponse<EmergencySessionDto>.ErrorResponse("No linked tag.");

            var session = await _emergencyRepository.GetActiveSessionByTagAsync(tag.Id);
            if (session == null || session.Status != "Pending")
                return ApiResponse<EmergencySessionDto>.ErrorResponse("No pending emergency.");

            if (IsExpired(session))
            {
                session.Status = "Expired";
                await _emergencyRepository.UpdateSessionAsync(session);
                return ApiResponse<EmergencySessionDto>.ErrorResponse("No pending emergency.");
            }

            var dto = MapToDto(session);
            dto.TagGuid = tag.Guid;
            return ApiResponse<EmergencySessionDto>.SuccessResponse(dto);
        }

        public async Task<ApiResponse<IEnumerable<EmergencyMessageDto>>> GetSessionMessagesAsync(int sessionId)
        {
            var messages = await _emergencyRepository.GetSessionMessagesAsync(sessionId);
            var dtos = messages.Select(m => new EmergencyMessageDto
            {
                Id = m.Id,
                SessionId = m.SessionId,
                SenderType = m.SenderType,
                SenderName = m.SenderName,
                Content = m.Content,
                CreatedAt = m.CreatedAt
            });
            return ApiResponse<IEnumerable<EmergencyMessageDto>>.SuccessResponse(dtos);
        }

        public async Task<ApiResponse<EmergencyMessageDto>> SendMessageAsync(SendMessageDto dto)
        {
            var session = await _emergencyRepository.GetSessionAsync(dto.SessionId);
            if (session == null) return ApiResponse<EmergencyMessageDto>.ErrorResponse("Session not found.");

            // Session validation: must be Acknowledged, not Closed, not Expired.
            if (session.Status != "Acknowledged")
                return ApiResponse<EmergencyMessageDto>.ErrorResponse($"Cannot send messages. Session is currently {session.Status}.");

            var message = new EmergencyMessage
            {
                SessionId = dto.SessionId,
                SenderType = dto.SenderType,
                SenderName = dto.SenderName,
                Content = dto.Content,
                CreatedAt = DateTime.UtcNow
            };

            var createdMessage = await _emergencyRepository.CreateMessageAsync(message);
            
            var resultDto = new EmergencyMessageDto
            {
                Id = createdMessage.Id,
                SessionId = createdMessage.SessionId,
                SenderType = createdMessage.SenderType,
                SenderName = createdMessage.SenderName,
                Content = createdMessage.Content,
                CreatedAt = createdMessage.CreatedAt
            };

            return ApiResponse<EmergencyMessageDto>.SuccessResponse(resultDto);
        }

        private bool IsExpired(EmergencySession session)
        {
            var now = DateTime.UtcNow;
            if (session.Status == "Pending")
            {
                return (now - session.CreatedAt).TotalMinutes > 2; // 2 minutes for pending
            }
            if (session.Status == "Acknowledged")
            {
                // Acknowledged sessions expire after 1 hour of inactivity (no new messages/etc)
                // For now, we use AcknowledgedAt as the reference
                return session.AcknowledgedAt.HasValue && (now - session.AcknowledgedAt.Value).TotalHours > 1;
            }
            return false;
        }

        private EmergencySessionDto MapToDto(EmergencySession session)
        {
            return new EmergencySessionDto
            {
                Id = session.Id,
                TagId = session.TagId,
                TagGuid = session.Tag?.Guid,
                Status = session.Status,
                Latitude = session.Latitude,
                Longitude = session.Longitude,
                CreatedAt = session.CreatedAt,
                AcknowledgedAt = session.AcknowledgedAt,
                GuardianName = session.Guardian?.FullName
            };
        }
    }
}