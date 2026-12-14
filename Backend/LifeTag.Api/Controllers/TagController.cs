using LifeTag.Contracts.DTOs;
using LifeTag.Core.Interfaces;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace LifeTag.Api.Controllers
{
    [ApiController]
    [Route("api")]
    public class TagController : ControllerBase
    {
        private readonly ITagService _tagService;

        public TagController(ITagService tagService)
        {
            _tagService = tagService;
        }

        [HttpPost("verify-pin")]
        public async Task<IActionResult> VerifyPin([FromBody] TagVerifyDto dto)
        {
            if (string.IsNullOrWhiteSpace(dto.Guid))
            {
                return BadRequest(new { success = false, message = "Invalid Tag identifier" });
            }

            var result = await _tagService.VerifyTagPinAsync(dto.Guid, dto.Pin);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("link-tag")]
        public async Task<IActionResult> LinkTag([FromBody] TagVerifyDto dto, [FromQuery] int userId)
        {
            if (string.IsNullOrWhiteSpace(dto.Guid))
                return BadRequest(new { success = false, message = "Invalid Tag identifier" });

            var result = await _tagService.LinkTagToUserAsync(userId, dto.Guid, dto.Pin);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpGet("active-tag/{userId}")]
        public async Task<IActionResult> GetActiveTag(int userId)
        {
            var result = await _tagService.GetActiveTagAsync(userId);
            if (!result.Success) return NotFound(result);
            return Ok(result);
        }

        [HttpGet("tag/{tagGuid}/pin-status")]
        public async Task<IActionResult> GetPinStatus(string tagGuid)
        {
            var result = await _tagService.GetPinStatusAsync(tagGuid);
            if (!result.Success) return NotFound(result);
            return Ok(result);
        }

        [HttpGet("tag/{tagGuid}/owner")]
        public async Task<IActionResult> GetOwnerStatus(string tagGuid, [FromQuery] int userId)
        {
            var result = await _tagService.CheckOwnershipAsync(tagGuid, userId);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPut("tag/{userId}/pin-settings")]
        public async Task<IActionResult> UpdatePinSettings(int userId, [FromBody] TagPinSettingsDto dto)
        {
            var result = await _tagService.UpdatePinSettingsAsync(userId, dto.IsPinProtected, dto.Pin);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("tag/deactivate")]
        public async Task<IActionResult> DeactivateTag([FromQuery] int userId)
        {
            var result = await _tagService.DeactivateTagAsync(userId);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("tag/report-stolen-or-missing")]
        public async Task<IActionResult> ReportStolenOrMissing([FromQuery] int userId)
        {
            var result = await _tagService.ReportStolenOrMissingAsync(userId);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("tag/recover-stolen-or-missing")]
        public async Task<IActionResult> RecoverStolenOrMissing([FromBody] RecoverStolenTagDto dto)
        {
            var result = await _tagService.RecoverStolenOrMissingAsync(dto.Guid, dto.Email, dto.Password);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }
    }
}
