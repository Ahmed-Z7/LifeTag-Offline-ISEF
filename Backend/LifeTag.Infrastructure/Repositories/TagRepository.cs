using LifeTag.Core.Entities;
using LifeTag.Core.Helpers;
using LifeTag.Core.Interfaces;
using LifeTag.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;
using System;
using System.Threading.Tasks;

namespace LifeTag.Infrastructure.Repositories
{
    public class TagRepository : ITagRepository
    {
        private readonly LifeTagDbContext _context;

        public TagRepository(LifeTagDbContext context)
        {
            _context = context;
        }

        public async Task<Tag?> GetByGuidAsync(Guid guid)
        {
            return await _context.Tags
                .Include(t => t.EmergencyGuardian)
                .Include(t => t.User)
                    .ThenInclude(u => u!.Profile)
                .FirstOrDefaultAsync(t => t.Guid == guid);
        }

        public async Task<Tag?> GetByShortCodeAsync(string shortCode)
        {
            var normalized = TagCodeHelper.NormalizeShortCode(shortCode);
            return await _context.Tags
                .Include(t => t.EmergencyGuardian)
                .Include(t => t.User)
                    .ThenInclude(u => u!.Profile)
                .FirstOrDefaultAsync(t => t.ShortCode == normalized);
        }

        public async Task<Tag?> GetByIdentifierAsync(string identifier)
        {
            if (string.IsNullOrWhiteSpace(identifier))
            {
                return null;
            }

            var trimmed = identifier.Trim();
            if (Guid.TryParse(trimmed, out var guid))
            {
                return await GetByGuidAsync(guid);
            }

            return await GetByShortCodeAsync(trimmed);
        }

        public async Task<Tag?> GetByUserIdAsync(int userId)
        {
            return await _context.Tags.FirstOrDefaultAsync(t => t.UserId == userId);
        }

        public async Task<Tag?> GetByGuardianIdAsync(int guardianId)
        {
            return await _context.Tags
                .Include(t => t.User)
                    .ThenInclude(u => u!.Profile)
                .FirstOrDefaultAsync(t => t.EmergencyGuardianId == guardianId);
        }

        public async Task UpdateAsync(Tag tag)
        {
            _context.Tags.Update(tag);
            await Task.CompletedTask;
        }

        public async Task SaveChangesAsync()
        {
            await _context.SaveChangesAsync();
        }
    }
}
