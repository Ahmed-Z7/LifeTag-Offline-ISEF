using System;

namespace LifeTag.Core.Entities
{
    public class EmergencySession
    {
        public int Id { get; set; }
        public int TagId { get; set; }
        public Tag Tag { get; set; } = null!;
        
        public int? GuardianId { get; set; }
        public EmergencyGuardian? Guardian { get; set; }
        
        public decimal Latitude { get; set; }
        public decimal Longitude { get; set; }
        
        // Status: Pending, Acknowledged, Expired
        public string Status { get; set; } = "Pending"; 
        
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime? AcknowledgedAt { get; set; }
        
        public ICollection<EmergencyMessage> Messages { get; set; } = new List<EmergencyMessage>();
    }
}
