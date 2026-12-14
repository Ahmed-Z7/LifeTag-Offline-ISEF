using LifeTag.Contracts.DTOs;
using LifeTag.Contracts.Responses;
using System.Threading.Tasks;

namespace LifeTag.Core.Interfaces
{
    public interface IGuardianAuthService
    {
        Task<ApiResponse<AuthResponseDto>> SignUpAsync(SignUpDto signUpDto);
        Task<ApiResponse<AuthResponseDto>> SignInAsync(SignInDto signInDto);
        Task<ApiResponse<bool>> UpdateFcmTokenAsync(UpdateFcmTokenDto dto);
        Task<ApiResponse<bool>> LinkTagAsync(int guardianId, string tagCode);
        Task<ApiResponse<bool>> DelinkTagAsync(int guardianId);
        Task<ApiResponse<object>> GetLinkedTagAsync(int guardianId);
    }
}
