using LifeTag.Core.Entities;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace LifeTag.Core.Interfaces
{
    public interface IEmergencyRepository
    {
        Task<EmergencySession> CreateSessionAsync(EmergencySession session);
        Task<EmergencySession?> GetSessionAsync(int id);
        Task<EmergencySession?> GetActiveSessionByTagAsync(int tagId);
        Task<EmergencySession?> GetActiveSessionByGuardianAsync(int guardianId);
        Task UpdateSessionAsync(EmergencySession session);
        
        Task<EmergencyMessage> CreateMessageAsync(EmergencyMessage message);
        Task<IEnumerable<EmergencyMessage>> GetSessionMessagesAsync(int sessionId);
    }
}
