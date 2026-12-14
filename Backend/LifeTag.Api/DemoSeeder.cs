using LifeTag.Contracts.DTOs;
using LifeTag.Core.Entities;
using LifeTag.Core.Interfaces;
using LifeTag.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;

namespace LifeTag.Api
{
    /// <summary>
    /// Creates a ready-to-show demo the first time the server starts on a new laptop:
    /// one bracelet owner with a full medical profile, linked to bracelet A7K92M (PIN 1234),
    /// and one guardian account linked to the same bracelet.
    /// </summary>
    public static class DemoSeeder
    {
        public const string DemoTagCode = "A7K92M";
        public const string OwnerEmail = "owner@lifetag.demo";
        public const string GuardianEmail = "guardian@lifetag.demo";
        public const string DemoPassword = "demo1234";

        public static async Task SeedAsync(IServiceProvider services)
        {
            var db = services.GetRequiredService<LifeTagDbContext>();
            if (await db.Users.AnyAsync(u => u.Email == OwnerEmail)) return;

            var owner = new User { FullName = "Omar Hassan", Email = OwnerEmail, PasswordHash = DemoPassword };
            db.Users.Add(owner);
            await db.SaveChangesAsync();

            var guardian = await db.EmergencyGuardians.FirstOrDefaultAsync(g => g.Email == GuardianEmail);
            if (guardian == null)
            {
                guardian = new EmergencyGuardian { FullName = "Mona Hassan", Email = GuardianEmail, PasswordHash = DemoPassword };
                db.EmergencyGuardians.Add(guardian);
                await db.SaveChangesAsync();
            }

            var tag = await db.Tags.FirstAsync(t => t.ShortCode == DemoTagCode);
            tag.UserId = owner.Id;
            tag.IsActive = true;
            tag.IsPinProtected = true;
            tag.IsStolenOrMissing = false;
            tag.EmergencyGuardianId = guardian.Id;
            await db.SaveChangesAsync();

            var profileService = services.GetRequiredService<IProfileService>();
            await profileService.SaveProfileAsync(new ProfileDto
            {
                UserId = owner.Id,
                FullName = "Omar Hassan",
                Dob = "1958-03-12",
                BloodType = "A+",
                MedicalConditions = new[] { "Type 2 Diabetes", "Hypertension" },
                Medications = new[] { "Metformin 500 mg (twice daily)", "Amlodipine 5 mg (daily)" },
                Allergies = new[] { "Penicillin" },
                EmergencyContacts = new List<EmergencyContactDto>
                {
                    new() { Name = "Mona Hassan", PhoneNumber = "+20 100 000 0000", Relation = "Daughter" }
                },
                Notes = "Carries glucose tablets. Check blood sugar first if confused or unconscious."
            });

            Console.WriteLine($"Demo data created: bracelet {DemoTagCode} (PIN 1234), owner {OwnerEmail}, guardian {GuardianEmail}, password {DemoPassword}");
        }
    }
}
