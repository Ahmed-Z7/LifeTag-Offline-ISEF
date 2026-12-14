using System;

namespace LifeTag.Core.DTOs
{
    public class TriggerEmergencyDto
    {
        public Guid TagGuid { get; set; }
        public decimal Latitude { get; set; }
        public decimal Longitude { get; set; }
    }

    public class AcknowledgeEmergencyDto
    {
        public int SessionId { get; set; }
        public int GuardianId { get; set; }
    }

    public class SendMessageDto
    {
        public int SessionId { get; set; }
        public string SenderType { get; set; } = string.Empty;
        public string SenderName { get; set; } = string.Empty;
        public string Content { get; set; } = string.Empty;
    }

    public class EmergencyMessageDto
    {
        public int Id { get; set; }
        public int SessionId { get; set; }
        public string SenderType { get; set; } = string.Empty;
        public string SenderName { get; set; } = string.Empty;
        public string Content { get; set; } = string.Empty;
        public DateTime CreatedAt { get; set; }
    }

    public class CloseEmergencyDto
    {
        public int SessionId { get; set; }
        public int GuardianId { get; set; }
    }

    public class EmergencySessionDto
    {
        public int Id { get; set; }
        public int TagId { get; set; }
        public Guid? TagGuid { get; set; }
        public string Status { get; set; } = string.Empty;
        public decimal Latitude { get; set; }
        public decimal Longitude { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? AcknowledgedAt { get; set; }
        public string? GuardianName { get; set; }
    }
}
