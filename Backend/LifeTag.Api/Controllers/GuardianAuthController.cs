using LifeTag.Contracts.DTOs;
using LifeTag.Core.Interfaces;
using Microsoft.AspNetCore.Mvc;
using System.Threading.Tasks;

namespace LifeTag.Api.Controllers
{
    [ApiController]
    [Route("api/guardian")]
    public class GuardianAuthController : ControllerBase
    {
        private readonly IGuardianAuthService _authService;

        public GuardianAuthController(IGuardianAuthService authService)
        {
            _authService = authService;
        }

        [HttpPost("signup")]
        public async Task<IActionResult> SignUp([FromBody] SignUpDto signUpDto)
        {
            var result = await _authService.SignUpAsync(signUpDto);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("signin")]
        public async Task<IActionResult> SignIn([FromBody] SignInDto signInDto)
        {
            var result = await _authService.SignInAsync(signInDto);
            if (!result.Success) return Unauthorized(result);
            return Ok(result);
        }

        [HttpPut("fcm-token")]
        public async Task<IActionResult> UpdateFcmToken([FromBody] UpdateFcmTokenDto dto)
        {
            var result = await _authService.UpdateFcmTokenAsync(dto);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("link-tag")]
        public async Task<IActionResult> LinkTag([FromQuery] int guardianId, [FromQuery] string tagCode)
        {
            var result = await _authService.LinkTagAsync(guardianId, tagCode);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("delink-tag")]
        public async Task<IActionResult> DelinkTag([FromQuery] int guardianId)
        {
            var result = await _authService.DelinkTagAsync(guardianId);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpGet("status")]
        public async Task<IActionResult> GetStatus([FromQuery] int guardianId)
        {
            var result = await _authService.GetLinkedTagAsync(guardianId);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }
    }
}
