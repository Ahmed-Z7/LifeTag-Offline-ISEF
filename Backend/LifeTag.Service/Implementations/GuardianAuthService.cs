using LifeTag.Contracts.DTOs;
using LifeTag.Contracts.Responses;
using LifeTag.Core.Entities;
using LifeTag.Core.Interfaces;
using System;
using System.Threading.Tasks;

namespace LifeTag.Service.Implementations
{
    public class GuardianAuthService : IGuardianAuthService
    {
        private readonly IGuardianRepository _guardianRepository;
        private readonly ITagRepository _tagRepository;

        public GuardianAuthService(IGuardianRepository guardianRepository, ITagRepository tagRepository)
        {
            _guardianRepository = guardianRepository;
            _tagRepository = tagRepository;
        }

        public async Task<ApiResponse<bool>> LinkTagAsync(int guardianId, string tagCode)
        {
            var tag = await _tagRepository.GetByIdentifierAsync(tagCode);
            if (tag == null) return ApiResponse<bool>.ErrorResponse("Tag not found.");

            tag.EmergencyGuardianId = guardianId;
            await _tagRepository.UpdateAsync(tag);
            await _tagRepository.SaveChangesAsync();

            return ApiResponse<bool>.SuccessResponse(true, "Tag linked successfully.");
        }

        public async Task<ApiResponse<bool>> DelinkTagAsync(int guardianId)
        {
            var tag = await _tagRepository.GetByGuardianIdAsync(guardianId);
            if (tag == null) return ApiResponse<bool>.ErrorResponse("No linked tag found to delink.");

            tag.EmergencyGuardianId = null;
            await _tagRepository.UpdateAsync(tag);
            await _tagRepository.SaveChangesAsync();

            return ApiResponse<bool>.SuccessResponse(true, "Tag delinked successfully.");
        }

        public async Task<ApiResponse<object>> GetLinkedTagAsync(int guardianId)
        {
            var tag = await _tagRepository.GetByGuardianIdAsync(guardianId);
            if (tag == null) return ApiResponse<object>.SuccessResponse(null, "No tag linked.");

            return ApiResponse<object>.SuccessResponse(new
            {
                TagId = tag.Id,
                TagGuid = tag.Guid,
                OwnerName = tag.User?.FullName ?? "Unknown User"
            }, "Linked tag found.");
        }

        public async Task<ApiResponse<AuthResponseDto>> SignUpAsync(SignUpDto signUpDto)
        {
            var existing = await _guardianRepository.GetByEmailAsync(signUpDto.Email);
            if (existing != null)
            {
                return ApiResponse<AuthResponseDto>.ErrorResponse("Guardian account already exists");
            }

            var guardian = new EmergencyGuardian
            {
                FullName = signUpDto.FullName,
                Email = signUpDto.Email,
                PasswordHash = signUpDto.Password // Plain text for now as per project's current simple auth pattern
            };

            await _guardianRepository.AddAsync(guardian);
            await _guardianRepository.SaveChangesAsync();

            return ApiResponse<AuthResponseDto>.SuccessResponse(new AuthResponseDto
            {
                Id = guardian.Id,
                FullName = guardian.FullName,
                Email = guardian.Email,
                Token = Guid.NewGuid().ToString() // Simple session token
            }, "Guardian registration successful");
        }

        public async Task<ApiResponse<AuthResponseDto>> SignInAsync(SignInDto signInDto)
        {
            var guardian = await _guardianRepository.GetByEmailAsync(signInDto.Email);
            if (guardian == null || guardian.PasswordHash != signInDto.Password)
            {
                return ApiResponse<AuthResponseDto>.ErrorResponse("Invalid guardian credentials");
            }

            return ApiResponse<AuthResponseDto>.SuccessResponse(new AuthResponseDto
            {
                Id = guardian.Id,
                FullName = guardian.FullName,
                Email = guardian.Email,
                Token = Guid.NewGuid().ToString() // Simple session token
            }, "Guardian sign-in successful");
        }

        public async Task<ApiResponse<bool>> UpdateFcmTokenAsync(UpdateFcmTokenDto dto)
        {
            var guardian = await _guardianRepository.GetByIdAsync(dto.GuardianId);
            if (guardian == null) return ApiResponse<bool>.ErrorResponse("Guardian not found");

            guardian.FcmToken = dto.FcmToken;
            await _guardianRepository.UpdateAsync(guardian);
            await _guardianRepository.SaveChangesAsync();

            return ApiResponse<bool>.SuccessResponse(true, "FCM token updated successfully");
        }
    }
}
