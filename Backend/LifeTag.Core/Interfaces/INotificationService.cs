using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace LifeTag.Core.Interfaces
{
    public interface INotificationService
    {
        Task SendEmergencyAlertAsync(string fcmToken, int sessionId, Guid tagGuid, decimal latitude, decimal longitude);
    }
}
