using System;

namespace LifeTag.Core.Entities
{
    public class EmergencyMessage
    {
        public int Id { get; set; }
        
        public int SessionId { get; set; }
        public EmergencySession Session { get; set; } = null!;
        
        public string SenderType { get; set; } = string.Empty; // "Guardian" or "Responder"
        public string SenderName { get; set; } = string.Empty;
        
        public string Content { get; set; } = string.Empty;
        
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
}
