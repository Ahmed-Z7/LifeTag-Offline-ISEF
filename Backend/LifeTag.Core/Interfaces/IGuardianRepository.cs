using LifeTag.Core.Entities;
using System.Threading.Tasks;

namespace LifeTag.Core.Interfaces
{
    public interface IGuardianRepository
    {
        Task<EmergencyGuardian?> GetByIdAsync(int id);
        Task<EmergencyGuardian?> GetByEmailAsync(string email);
        Task AddAsync(EmergencyGuardian guardian);
        Task UpdateAsync(EmergencyGuardian guardian);
        Task SaveChangesAsync();
    }
}
