using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using LifeTag.Infrastructure.Data;
using LifeTag.Contracts.DTOs;
using LifeTag.Core.Entities;
using LifeTag.Core.Helpers;

namespace LifeTag.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class AdminController : ControllerBase
    {
        private readonly LifeTagDbContext _context;

        public AdminController(LifeTagDbContext context)
        {
            _context = context;
        }

        // --- Tags ---

        [HttpGet("tags")]
        public async Task<IActionResult> GetTags()
        {
            var tags = await _context.Tags
                .Include(t => t.User)
                .Include(t => t.EmergencyGuardian)
                .Select(t => new AdminTagDto
                {
                    Id = t.Id,
                    Guid = t.Guid.ToString(),
                    ShortCode = t.ShortCode,
                    Pin = t.Pin,
                    IsActive = t.IsActive,
                    IsPinProtected = t.IsPinProtected,
                    LinkedUserId = t.UserId,
                    LinkedUserName = t.User != null ? t.User.FullName : null,
                    HasGuardian = t.EmergencyGuardianId.HasValue,
                    GuardianName = t.EmergencyGuardian != null ? t.EmergencyGuardian.FullName : null,
                    IsStolenOrMissing = t.IsStolenOrMissing
                })
                .ToListAsync();

            return Ok(tags);
        }

        [HttpPost("tags")]
        public async Task<IActionResult> CreateTag(AdminTagDto dto)
        {
            var pin = string.IsNullOrWhiteSpace(dto.Pin) ? "1234" : dto.Pin.Trim();
            if (!TagCodeHelper.IsValidPin(pin))
            {
                return BadRequest(new { message = "PIN must be 4 to 12 letters or numbers." });
            }

            string shortCode;
            if (!string.IsNullOrWhiteSpace(dto.ShortCode))
            {
                if (!TagCodeHelper.IsValidShortCode(dto.ShortCode))
                {
                    return BadRequest(new { message = "ShortCode must be 4 to 16 letters or numbers." });
                }
                shortCode = TagCodeHelper.NormalizeShortCode(dto.ShortCode);
                if (await _context.Tags.AnyAsync(t => t.ShortCode == shortCode))
                {
                    return BadRequest(new { message = "ShortCode already exists." });
                }
            }
            else
            {
                do
                {
                    shortCode = TagCodeHelper.GenerateShortCode();
                } while (await _context.Tags.AnyAsync(t => t.ShortCode == shortCode));
            }

            var tag = new Tag
            {
                Guid = Guid.TryParse(dto.Guid, out var g) ? g : Guid.NewGuid(),
                ShortCode = shortCode,
                Pin = pin,
                IsPinProtected = true,
                IsActive = false
            };
            _context.Tags.Add(tag);
            await _context.SaveChangesAsync();
            return Ok(tag);
        }

        [HttpPut("tags/{id}")]
        public async Task<IActionResult> UpdateTag(int id, AdminTagDto dto)
        {
            var tag = await _context.Tags.FindAsync(id);
            if (tag == null) return NotFound();

            if (!TagCodeHelper.IsValidPin(dto.Pin))
            {
                return BadRequest(new { message = "PIN must be 4 to 12 letters or numbers." });
            }

            if (!string.IsNullOrWhiteSpace(dto.ShortCode))
            {
                if (!TagCodeHelper.IsValidShortCode(dto.ShortCode))
                {
                    return BadRequest(new { message = "ShortCode must be 4 to 16 letters or numbers." });
                }

                var normalizedCode = TagCodeHelper.NormalizeShortCode(dto.ShortCode);
                if (!string.Equals(tag.ShortCode, normalizedCode, StringComparison.Ordinal) &&
                    await _context.Tags.AnyAsync(t => t.Id != id && t.ShortCode == normalizedCode))
                {
                    return BadRequest(new { message = "ShortCode already exists." });
                }

                tag.ShortCode = normalizedCode;
            }

            tag.Pin = dto.Pin.Trim();
            tag.IsPinProtected = dto.IsPinProtected;
            
            // Lifecycle Logic: Handle Link/Unlink
            if (dto.LinkedUserId != tag.UserId)
            {
                tag.UserId = dto.LinkedUserId;
                tag.IsActive = dto.LinkedUserId.HasValue;
            }

            await _context.SaveChangesAsync();
            return Ok();
        }

        [HttpPut("tags/{id}/stolen-or-missing")]
        public async Task<IActionResult> UpdateTagStolenOrMissingStatus(int id, [FromBody] AdminTagStolenOrMissingDto dto)
        {
            var tag = await _context.Tags.FindAsync(id);
            if (tag == null) return NotFound();

            tag.IsStolenOrMissing = dto.IsStolenOrMissing;
            if (dto.IsStolenOrMissing)
            {
                tag.PreviousOwnerUserId = tag.UserId;
                tag.UserId = null;
                tag.IsActive = false;
                tag.EmergencyGuardianId = null;
            }
            else
            {
                tag.PreviousOwnerUserId = null;
            }

            await _context.SaveChangesAsync();
            return Ok(new { success = true, isStolenOrMissing = tag.IsStolenOrMissing });
        }

        [HttpDelete("tags/{id}")]
        public async Task<IActionResult> DeleteTag(int id)
        {
            var tag = await _context.Tags.FindAsync(id);
            if (tag == null) return NotFound();

            _context.Tags.Remove(tag);
            await _context.SaveChangesAsync();
            return Ok();
        }

        // --- Users ---

        [HttpGet("users")]
        public async Task<IActionResult> GetUsers()
        {
            var users = await _context.Users
                .Include(u => u.ActiveTag)
                .Select(u => new AdminUserDto
                {
                    Id = u.Id,
                    FullName = u.FullName,
                    Email = u.Email,
                    LinkedTagGuid = u.ActiveTag != null ? u.ActiveTag.Guid.ToString() : null,
                    LinkedTagShortCode = u.ActiveTag != null ? u.ActiveTag.ShortCode : null
                })
                .ToListAsync();

            return Ok(users);
        }

        [HttpPost("users")]
        public async Task<IActionResult> CreateUser(AdminUserDto dto)
        {
            var user = new User
            {
                FullName = dto.FullName,
                Email = dto.Email,
                PasswordHash = "password123" // Default password for admin-created users
            };
            _context.Users.Add(user);
            await _context.SaveChangesAsync();
            return Ok(user);
        }

        [HttpDelete("users/{id}")]
        public async Task<IActionResult> DeleteUser(int id)
        {
            var user = await _context.Users.Include(u => u.ActiveTag).FirstOrDefaultAsync(u => u.Id == id);
            if (user == null) return NotFound();

            // Lifecycle: Unlink tag before deleting user
            if (user.ActiveTag != null)
            {
                user.ActiveTag.UserId = null;
                user.ActiveTag.IsActive = false;
            }

            _context.Users.Remove(user);
            await _context.SaveChangesAsync();
            return Ok();
        }

        // --- System Reset ---

        [HttpPost("reset-system")]
        public async Task<IActionResult> ResetSystem()
        {
            // 1. Delete all users (cascades to profiles, sections, entries)
            var users = await _context.Users.ToListAsync();
            _context.Users.RemoveRange(users);

            // 2. Reset all tags to unlinked, inactive, and PIN protected state
            var tags = await _context.Tags.ToListAsync();
            foreach (var tag in tags)
            {
                tag.UserId = null;
                tag.IsActive = false;
                tag.IsPinProtected = true;
                tag.IsStolenOrMissing = false;
                tag.PreviousOwnerUserId = null;
            }

            await _context.SaveChangesAsync();
            return Ok(new { success = true, message = "System reset complete. All users deleted and tags unlinked." });
        }
    }
}
