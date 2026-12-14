using LifeTag.Core.Interfaces;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Threading.Tasks;
using FirebaseAdmin.Messaging;

namespace LifeTag.Infrastructure.Services
{
    public class FcmNotificationService : INotificationService
    {
        public async Task SendEmergencyAlertAsync(string fcmToken, int sessionId, Guid tagGuid, decimal latitude, decimal longitude)
        {
            if (FirebaseAdmin.FirebaseApp.DefaultInstance == null)
            {
                // Offline mode: no Firebase. The guardian app picks the alert up by polling.
                return;
            }

            try
            {
                var latStr = latitude.ToString(CultureInfo.InvariantCulture);
                var lngStr = longitude.ToString(CultureInfo.InvariantCulture);

                // Android uses high-priority data-only payload so the native BroadcastReceiver
                // wakes the locked screen, rings USAGE_ALARM audio, and opens the full-screen SOS UI
                // even when the app is completely closed.
                var message = new Message()
                {
                    Token = fcmToken,
                    Data = new Dictionary<string, string>()
                    {
                        { "type", "emergency" },
                        { "sessionId", sessionId.ToString(CultureInfo.InvariantCulture) },
                        { "tagGuid", tagGuid.ToString() },
                        { "latitude", latStr },
                        { "longitude", lngStr },
                        { "timestamp", DateTime.UtcNow.ToString("O") },
                        { "title", "LIFE TAG SOS ALERT" },
                        { "body", "Emergency triggered! Tap to respond immediately." }
                    },
                    Android = new AndroidConfig()
                    {
                        Priority = Priority.High,
                        DirectBootOk = true,
                        TimeToLive = TimeSpan.FromMinutes(2),
                    },
                    Apns = new ApnsConfig()
                    {
                        Headers = new Dictionary<string, string>()
                        {
                            { "apns-priority", "10" },
                            { "apns-push-type", "alert" }
                        },
                        Aps = new Aps()
                        {
                            Alert = new ApsAlert()
                            {
                                Title = "LIFE TAG SOS ALERT",
                                Body = "Emergency triggered! Tap to respond immediately."
                            },
                            Sound = "default",
                            ContentAvailable = true
                        }
                    }
                };

                string response = await FirebaseMessaging.DefaultInstance.SendAsync(message);
                Console.WriteLine($"Successfully sent emergency data message: {response}");
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error sending FCM notification: {ex.Message}");
            }
        }
    }
}
