using LifeTag.Core.DTOs;
using LifeTag.Contracts.Responses;
using System;
using System.Threading.Tasks;

namespace LifeTag.Core.Interfaces
{
    public interface IEmergencyService
    {
        Task<ApiResponse<EmergencySessionDto>> TriggerEmergencyAsync(TriggerEmergencyDto dto);
        Task<ApiResponse<EmergencySessionDto>> AcknowledgeSessionAsync(AcknowledgeEmergencyDto dto);
        Task<ApiResponse<bool>> CloseSessionAsync(CloseEmergencyDto dto);
        Task<ApiResponse<EmergencySessionDto>> GetSessionDetailsAsync(int sessionId);
        Task<ApiResponse<EmergencySessionDto>> GetActiveSessionByGuardianAsync(int guardianId);
        Task<ApiResponse<EmergencySessionDto>> GetPendingSessionForGuardianAsync(int guardianId);
        
        Task<ApiResponse<IEnumerable<EmergencyMessageDto>>> GetSessionMessagesAsync(int sessionId);
        Task<ApiResponse<EmergencyMessageDto>> SendMessageAsync(SendMessageDto dto);
    }
}
