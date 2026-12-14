using LifeTag.Core.Entities;
using System;
using System.Threading.Tasks;

namespace LifeTag.Core.Interfaces
{
    public interface ITagRepository
    {
        Task<Tag?> GetByGuidAsync(Guid guid);
        Task<Tag?> GetByShortCodeAsync(string shortCode);
        Task<Tag?> GetByIdentifierAsync(string identifier);
        Task<Tag?> GetByUserIdAsync(int userId);
        Task<Tag?> GetByGuardianIdAsync(int guardianId);
        Task UpdateAsync(Tag tag);
        Task SaveChangesAsync();
    }
}
