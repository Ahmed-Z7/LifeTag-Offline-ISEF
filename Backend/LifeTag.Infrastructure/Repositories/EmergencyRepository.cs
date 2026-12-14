using LifeTag.Core.Entities;
using LifeTag.Core.Interfaces;
using LifeTag.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;

namespace LifeTag.Infrastructure.Repositories
{
    public class EmergencyRepository : IEmergencyRepository
    {
        private readonly LifeTagDbContext _context;

        public EmergencyRepository(LifeTagDbContext context)
        {
            _context = context;
        }

        public async Task<EmergencySession> CreateSessionAsync(EmergencySession session)
        {
            _context.EmergencySessions.Add(session);
            await _context.SaveChangesAsync();
            return session;
        }

        public async Task<EmergencySession?> GetSessionAsync(int id)
        {
            return await _context.EmergencySessions
                .Include(s => s.Tag)
                .Include(s => s.Guardian)
                .FirstOrDefaultAsync(s => s.Id == id);
        }

        public async Task<EmergencySession?> GetActiveSessionByTagAsync(int tagId)
        {
            return await _context.EmergencySessions
                .Where(s => s.TagId == tagId && (s.Status == "Pending" || s.Status == "Acknowledged"))
                .OrderByDescending(s => s.CreatedAt)
                .FirstOrDefaultAsync();
        }

        public async Task<EmergencySession?> GetActiveSessionByGuardianAsync(int guardianId)
        {
            return await _context.EmergencySessions
                .Include(s => s.Tag)
                .Include(s => s.Guardian)
                .Where(s => s.GuardianId == guardianId && s.Status == "Acknowledged")
                .OrderByDescending(s => s.AcknowledgedAt)
                .FirstOrDefaultAsync();
        }

        public async Task UpdateSessionAsync(EmergencySession session)
        {
            _context.Entry(session).State = EntityState.Modified;
            await _context.SaveChangesAsync();
        }

        public async Task<EmergencyMessage> CreateMessageAsync(EmergencyMessage message)
        {
            _context.EmergencyMessages.Add(message);
            await _context.SaveChangesAsync();
            return message;
        }

        public async Task<IEnumerable<EmergencyMessage>> GetSessionMessagesAsync(int sessionId)
        {
            return await _context.EmergencyMessages
                .Where(m => m.SessionId == sessionId)
                .OrderBy(m => m.CreatedAt)
                .ToListAsync();
        }
    }
}
