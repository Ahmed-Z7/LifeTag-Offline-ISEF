using LifeTag.Core.DTOs;
using LifeTag.Core.Interfaces;
using Microsoft.AspNetCore.Mvc;
using System.Threading.Tasks;

namespace LifeTag.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class EmergencyController : ControllerBase
    {
        private readonly IEmergencyService _emergencyService;

        public EmergencyController(IEmergencyService emergencyService)
        {
            _emergencyService = emergencyService;
        }

        [HttpPost("trigger")]
        public async Task<IActionResult> TriggerEmergency([FromBody] TriggerEmergencyDto dto)
        {
            var result = await _emergencyService.TriggerEmergencyAsync(dto);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("acknowledge")]
        public async Task<IActionResult> AcknowledgeEmergency([FromBody] AcknowledgeEmergencyDto dto)
        {
            var result = await _emergencyService.AcknowledgeSessionAsync(dto);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("close")]
        public async Task<IActionResult> CloseEmergency([FromBody] CloseEmergencyDto dto)
        {
            var result = await _emergencyService.CloseSessionAsync(dto);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpGet("session/{sessionId}")]
        public async Task<IActionResult> GetSessionDetails(int sessionId)
        {
            var result = await _emergencyService.GetSessionDetailsAsync(sessionId);
            if (!result.Success) return NotFound(result);
            return Ok(result);
        }

        [HttpGet("active-session/guardian/{guardianId}")]
        public async Task<IActionResult> GetActiveSessionByGuardian(int guardianId)
        {
            var result = await _emergencyService.GetActiveSessionByGuardianAsync(guardianId);
            if (!result.Success) return NotFound(result);
            return Ok(result);
        }

        [HttpGet("pending/guardian/{guardianId}")]
        public async Task<IActionResult> GetPendingForGuardian(int guardianId)
        {
            var result = await _emergencyService.GetPendingSessionForGuardianAsync(guardianId);
            return Ok(result);
        }

        [HttpGet("{sessionId}/messages")]
        public async Task<IActionResult> GetSessionMessages(int sessionId)
        {
            var result = await _emergencyService.GetSessionMessagesAsync(sessionId);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }

        [HttpPost("message")]
        public async Task<IActionResult> SendMessage([FromBody] SendMessageDto dto)
        {
            var result = await _emergencyService.SendMessageAsync(dto);
            if (!result.Success) return BadRequest(result);
            return Ok(result);
        }
    }
}
