namespace LifeTag.Contracts.DTOs
{
    public class UpdateFcmTokenDto
    {
        public int GuardianId { get; set; }
        public string FcmToken { get; set; } = string.Empty;
    }
}
