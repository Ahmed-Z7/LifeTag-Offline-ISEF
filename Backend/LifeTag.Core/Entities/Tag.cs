using System;

namespace LifeTag.Core.Entities
{
    public class Tag
    {
        public int Id { get; set; }
        public Guid Guid { get; set; }
        public string ShortCode { get; set; } = string.Empty;
        public string Pin { get; set; } = string.Empty;
        public bool IsPinProtected { get; set; } = true;
        public bool IsActive { get; set; } = false;
        public bool IsStolenOrMissing { get; set; } = false;
        public int? PreviousOwnerUserId { get; set; }
        
        public int? UserId { get; set; }
        public User? User { get; set; }

        // Emergency Response properties
        public int? EmergencyGuardianId { get; set; }
        public EmergencyGuardian? EmergencyGuardian { get; set; }
        public System.Collections.Generic.List<EmergencySession> Sessions { get; set; } = new();
    }
}
