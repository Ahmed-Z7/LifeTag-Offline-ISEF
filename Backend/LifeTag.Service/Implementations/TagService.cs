using LifeTag.Contracts.DTOs;
using LifeTag.Contracts.Responses;
using LifeTag.Core.Helpers;
using LifeTag.Core.Interfaces;
using System;
using System.Threading.Tasks;

namespace LifeTag.Service.Implementations
{
    public class TagService : ITagService
    {
        private readonly ITagRepository _tagRepository;
        private readonly IUserRepository _userRepository;

        public TagService(ITagRepository tagRepository, IUserRepository userRepository)
        {
            _tagRepository = tagRepository;
            _userRepository = userRepository;
        }

        public async Task<ApiResponse<object>> VerifyTagPinAsync(string tagIdentifier, string pin)
        {
            var tag = await _tagRepository.GetByIdentifierAsync(tagIdentifier);
            if (tag == null) return ApiResponse<object>.ErrorResponse("Tag not found");
            if (tag.IsStolenOrMissing) return ApiResponse<object>.ErrorResponse("This bracelet is stolen or missing and is not available for use currently");

            if (!string.Equals(tag.Pin.Trim(), pin?.Trim(), StringComparison.OrdinalIgnoreCase))
            {
                return ApiResponse<object>.ErrorResponse("Invalid PIN");
            }

            return ApiResponse<object>.SuccessResponse(new
            {
                IsLinked = tag.UserId.HasValue,
                Guid = tag.Guid,
                ShortCode = tag.ShortCode
            }, "PIN verified");
        }

        public async Task<ApiResponse<bool>> LinkTagToUserAsync(int userId, string tagIdentifier, string pin)
        {
            // 1. Verify PIN first
            var verifyResult = await VerifyTagPinAsync(tagIdentifier, pin);
            if (!verifyResult.Success) return ApiResponse<bool>.ErrorResponse(verifyResult.Message);

            // 2. Handle Old Tag Reassignment
            var oldTag = await _tagRepository.GetByUserIdAsync(userId);
            if (oldTag != null)
            {
                oldTag.UserId = null;
                oldTag.IsActive = false;
                await _tagRepository.UpdateAsync(oldTag);
            }

            // 3. Link New Tag
            var newTag = await _tagRepository.GetByIdentifierAsync(tagIdentifier);
            if (newTag == null) return ApiResponse<bool>.ErrorResponse("Tag not found");
            if (newTag.IsStolenOrMissing) return ApiResponse<bool>.ErrorResponse("This bracelet is stolen or missing and is not available for use currently");

            newTag.UserId = userId;
            newTag.IsActive = true;
            newTag.PreviousOwnerUserId = null;
            await _tagRepository.UpdateAsync(newTag);
            await _tagRepository.SaveChangesAsync();

            return ApiResponse<bool>.SuccessResponse(true, "Tag linked successfully");
        }

        public async Task<ApiResponse<TagResponseDto>> GetActiveTagAsync(int userId)
        {
            var tag = await _tagRepository.GetByUserIdAsync(userId);
            if (tag == null) return ApiResponse<TagResponseDto>.ErrorResponse("No active tag linked");

            return ApiResponse<TagResponseDto>.SuccessResponse(new TagResponseDto
            {
                Guid = tag.Guid,
                ShortCode = tag.ShortCode,
                IsActive = tag.IsActive,
                IsPinProtected = tag.IsPinProtected,
                IsStolenOrMissing = tag.IsStolenOrMissing,
                PinLength = string.IsNullOrEmpty(tag.Pin) ? 4 : tag.Pin.Length
            });
        }

        public async Task<ApiResponse<TagResponseDto>> GetPinStatusAsync(string tagIdentifier)
        {
            var tag = await _tagRepository.GetByIdentifierAsync(tagIdentifier);
            if (tag == null) return ApiResponse<TagResponseDto>.ErrorResponse("Tag not found");

            return ApiResponse<TagResponseDto>.SuccessResponse(new TagResponseDto
            {
                Guid = tag.Guid,
                ShortCode = tag.ShortCode,
                IsActive = tag.IsActive,
                IsPinProtected = tag.IsPinProtected,
                IsStolenOrMissing = tag.IsStolenOrMissing,
                PinLength = string.IsNullOrEmpty(tag.Pin) ? 4 : tag.Pin.Length
            });
        }

        public async Task<ApiResponse<bool>> CheckOwnershipAsync(string tagIdentifier, int userId)
        {
            var tag = await _tagRepository.GetByIdentifierAsync(tagIdentifier);
            if (tag == null) return ApiResponse<bool>.ErrorResponse("Tag not found");

            if (tag.UserId == userId)
            {
                return ApiResponse<bool>.SuccessResponse(true, "Ownership verified");
            }

            return ApiResponse<bool>.SuccessResponse(false, "Not the owner");
        }

        public async Task<ApiResponse<bool>> UpdatePinSettingsAsync(int userId, bool isPinProtected, string? pin)
        {
            var tag = await _tagRepository.GetByUserIdAsync(userId);
            if (tag == null) return ApiResponse<bool>.ErrorResponse("No active tag linked to this user");

            tag.IsPinProtected = isPinProtected;

            if (!string.IsNullOrWhiteSpace(pin))
            {
                if (!TagCodeHelper.IsValidPin(pin))
                {
                    return ApiResponse<bool>.ErrorResponse("PIN must be 4 to 12 letters or numbers.");
                }
                tag.Pin = pin.Trim();
            }

            await _tagRepository.UpdateAsync(tag);
            await _tagRepository.SaveChangesAsync();

            return ApiResponse<bool>.SuccessResponse(true, "PIN settings updated successfully");
        }

        public async Task<ApiResponse<bool>> DeactivateTagAsync(int userId)
        {
            var tag = await _tagRepository.GetByUserIdAsync(userId);
            if (tag == null) return ApiResponse<bool>.ErrorResponse("No active tag linked to this user");

            tag.UserId = null;
            tag.IsActive = false;

            await _tagRepository.UpdateAsync(tag);
            await _tagRepository.SaveChangesAsync();

            return ApiResponse<bool>.SuccessResponse(true, "Tag deactivated successfully");
        }

        public async Task<ApiResponse<bool>> ReportStolenOrMissingAsync(int userId)
        {
            var tag = await _tagRepository.GetByUserIdAsync(userId);
            if (tag == null) return ApiResponse<bool>.ErrorResponse("No active bracelet linked to this user");

            tag.IsStolenOrMissing = true;
            tag.PreviousOwnerUserId = userId;
            tag.UserId = null;
            tag.IsActive = false;
            tag.EmergencyGuardianId = null;

            await _tagRepository.UpdateAsync(tag);
            await _tagRepository.SaveChangesAsync();

            return ApiResponse<bool>.SuccessResponse(true, "Bracelet marked as stolen or missing and unlinked");
        }

        public async Task<ApiResponse<object>> RecoverStolenOrMissingAsync(string tagIdentifier, string email, string password)
        {
            var tag = await _tagRepository.GetByIdentifierAsync(tagIdentifier);
            if (tag == null) return ApiResponse<object>.ErrorResponse("Bracelet not found");

            if (!tag.IsStolenOrMissing)
            {
                return ApiResponse<object>.ErrorResponse("This bracelet is not in stolen or missing mode.");
            }

            var user = await _userRepository.GetByEmailAsync(email.Trim());
            if (user == null || user.PasswordHash != password)
            {
                return ApiResponse<object>.ErrorResponse("Invalid email or password.");
            }

            if (tag.PreviousOwnerUserId != user.Id)
            {
                return ApiResponse<object>.ErrorResponse("These credentials do not match the owner of this bracelet.");
            }

            tag.IsStolenOrMissing = false;
            tag.PreviousOwnerUserId = null;

            // Restore the bracelet directly to the owner if they have not linked another replacement tag
            var existingActiveTag = await _tagRepository.GetByUserIdAsync(user.Id);
            var relinked = existingActiveTag == null;
            if (relinked)
            {
                tag.UserId = user.Id;
                tag.IsActive = true;
            }
            else
            {
                tag.UserId = null;
                tag.IsActive = false;
            }

            await _tagRepository.UpdateAsync(tag);
            await _tagRepository.SaveChangesAsync();

            return ApiResponse<object>.SuccessResponse(new
            {
                Id = user.Id,
                FullName = user.FullName,
                Email = user.Email,
                Token = Guid.NewGuid().ToString(),
                Guid = tag.Guid,
                ShortCode = tag.ShortCode,
                Relinked = relinked
            }, "Bracelet unlocked and restored.");
        }
    }
}
