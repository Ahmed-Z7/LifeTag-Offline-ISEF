using LifeTag.Contracts.DTOs;
using LifeTag.Contracts.Responses;
using System;
using System.Threading.Tasks;

namespace LifeTag.Core.Interfaces
{
    public interface ITagService
    {
        Task<ApiResponse<object>> VerifyTagPinAsync(string tagIdentifier, string pin);
        Task<ApiResponse<bool>> LinkTagToUserAsync(int userId, string tagIdentifier, string pin);
        Task<ApiResponse<TagResponseDto>> GetActiveTagAsync(int userId);
        Task<ApiResponse<TagResponseDto>> GetPinStatusAsync(string tagIdentifier);
        Task<ApiResponse<bool>> CheckOwnershipAsync(string tagIdentifier, int userId);
        Task<ApiResponse<bool>> UpdatePinSettingsAsync(int userId, bool isPinProtected, string? pin);
        Task<ApiResponse<bool>> DeactivateTagAsync(int userId);
        Task<ApiResponse<bool>> ReportStolenOrMissingAsync(int userId);
        Task<ApiResponse<object>> RecoverStolenOrMissingAsync(string tagIdentifier, string email, string password);
    }

    public class TagResponseDto
    {
        public Guid Guid { get; set; }
        public string ShortCode { get; set; } = string.Empty;
        public bool IsActive { get; set; }
        public bool IsPinProtected { get; set; }
        public bool IsStolenOrMissing { get; set; }
        public int PinLength { get; set; } = 4;
    }
}
