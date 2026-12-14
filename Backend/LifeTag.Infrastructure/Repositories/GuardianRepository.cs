using LifeTag.Core.Entities;
using LifeTag.Core.Interfaces;
using LifeTag.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;
using System.Threading.Tasks;

namespace LifeTag.Infrastructure.Repositories
{
    public class GuardianRepository : IGuardianRepository
    {
        private readonly LifeTagDbContext _context;

        public GuardianRepository(LifeTagDbContext context)
        {
            _context = context;
        }

        public async Task<EmergencyGuardian?> GetByIdAsync(int id)
        {
            return await _context.EmergencyGuardians.FindAsync(id);
        }

        public async Task<EmergencyGuardian?> GetByEmailAsync(string email)
        {
            return await _context.EmergencyGuardians.FirstOrDefaultAsync(g => g.Email == email);
        }

        public async Task AddAsync(EmergencyGuardian guardian)
        {
            await _context.EmergencyGuardians.AddAsync(guardian);
        }

        public async Task UpdateAsync(EmergencyGuardian guardian)
        {
            _context.Entry(guardian).State = EntityState.Modified;
        }

        public async Task SaveChangesAsync()
        {
            await _context.SaveChangesAsync();
        }
    }
}
