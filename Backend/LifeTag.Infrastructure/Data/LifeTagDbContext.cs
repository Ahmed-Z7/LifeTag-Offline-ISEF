using LifeTag.Core.Entities;
using Microsoft.EntityFrameworkCore;

namespace LifeTag.Infrastructure.Data
{
    public class LifeTagDbContext : DbContext
    {
        public LifeTagDbContext(DbContextOptions<LifeTagDbContext> options) : base(options)
        {
        }

        public DbSet<User> Users { get; set; }
        public DbSet<Tag> Tags { get; set; }
        public DbSet<UserProfile> UserProfiles { get; set; }
        public DbSet<ProfileSection> ProfileSections { get; set; }
        public DbSet<ProfileEntry> ProfileEntries { get; set; }
        public DbSet<EmergencyGuardian> EmergencyGuardians { get; set; }
        public DbSet<EmergencySession> EmergencySessions { get; set; }
        public DbSet<EmergencyMessage> EmergencyMessages { get; set; }

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);

            // User Configuration
            modelBuilder.Entity<User>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.HasIndex(e => e.Email).IsUnique();
                entity.Property(e => e.FullName).IsRequired().HasMaxLength(100);
                entity.Property(e => e.Email).IsRequired().HasMaxLength(256);
                entity.Property(e => e.PasswordHash).IsRequired();
            });

            // Tag Configuration
            modelBuilder.Entity<Tag>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.HasIndex(e => e.Guid).IsUnique();
                entity.HasIndex(e => e.ShortCode).IsUnique();
                entity.HasIndex(e => e.UserId).IsUnique(); // Enforce 1:1 User-Tag relationship

                entity.Property(e => e.Guid).IsRequired();
                entity.Property(e => e.ShortCode).IsRequired().HasMaxLength(16);
                entity.Property(e => e.Pin).IsRequired();
                entity.Property(e => e.IsPinProtected).HasDefaultValue(true);
                entity.Property(e => e.IsActive).HasDefaultValue(false);
                entity.Property(e => e.IsStolenOrMissing).HasDefaultValue(false);

                // Relationship: One User has One Tag (Optional)
                entity.HasOne(t => t.User)
                    .WithOne(u => u.ActiveTag)
                    .HasForeignKey<Tag>(t => t.UserId)
                    .OnDelete(DeleteBehavior.SetNull); // Re-assignable
            });

            // UserProfile Configuration
            modelBuilder.Entity<UserProfile>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.HasIndex(e => e.UserId).IsUnique();

                // Relationship: One User has One Profile (Required)
                entity.HasOne(p => p.User)
                    .WithOne(u => u.Profile)
                    .HasForeignKey<UserProfile>(p => p.UserId)
                    .OnDelete(DeleteBehavior.Cascade);
            });

            // ProfileSection Configuration
            modelBuilder.Entity<ProfileSection>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Title).IsRequired().HasMaxLength(100);
                entity.Property(e => e.SectionType).IsRequired().HasMaxLength(50);
                entity.Property(e => e.DisplayOrder).HasDefaultValue(0);

                // Relationship: Profile 1:N Section
                entity.HasOne(s => s.UserProfile)
                    .WithMany(p => p.Sections)
                    .HasForeignKey(s => s.UserProfileId)
                    .OnDelete(DeleteBehavior.Cascade);
            });

            // ProfileEntry Configuration
            modelBuilder.Entity<ProfileEntry>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.DataJson).IsRequired();

                // Relationship: Section 1:N Entry
                entity.HasOne(e => e.ProfileSection)
                    .WithMany(s => s.Entries)
                    .HasForeignKey(e => e.ProfileSectionId)
                    .OnDelete(DeleteBehavior.Cascade);
            });

            // EmergencyGuardian Configuration
            modelBuilder.Entity<EmergencyGuardian>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.HasIndex(e => e.Email).IsUnique();
                entity.Property(e => e.FullName).IsRequired().HasMaxLength(100);
                entity.Property(e => e.Email).IsRequired().HasMaxLength(256);
            });

            // Tag Configuration Update for EmergencyGuardian
            modelBuilder.Entity<Tag>()
                .HasOne(t => t.EmergencyGuardian)
                .WithOne(g => g.Tag)
                .HasForeignKey<Tag>(t => t.EmergencyGuardianId)
                .OnDelete(DeleteBehavior.SetNull);

            // EmergencySession Configuration
            modelBuilder.Entity<EmergencySession>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.Latitude).HasPrecision(18, 10);
                entity.Property(e => e.Longitude).HasPrecision(18, 10);
                entity.Property(e => e.Status).IsRequired().HasMaxLength(20);

                entity.HasOne(s => s.Tag)
                    .WithMany(t => t.Sessions)
                    .HasForeignKey(s => s.TagId)
                    .OnDelete(DeleteBehavior.Cascade);
            });

            // EmergencyMessage Configuration
            modelBuilder.Entity<EmergencyMessage>(entity =>
            {
                entity.HasKey(e => e.Id);
                entity.Property(e => e.SenderType).IsRequired().HasMaxLength(50);
                entity.Property(e => e.SenderName).IsRequired().HasMaxLength(100);
                entity.Property(e => e.Content).IsRequired().HasMaxLength(500);

                entity.HasOne(m => m.Session)
                    .WithMany(s => s.Messages)
                    .HasForeignKey(m => m.SessionId)
                    .OnDelete(DeleteBehavior.Cascade);
            });

            // Seed Initial Tags (5 records) with fresh GUIDs, short codes, and Pin "1234"
            modelBuilder.Entity<Tag>().HasData(
                new Tag { Id = 1, Guid = new Guid("b1e84d41-35b8-4c3e-9088-2c26f04f29a0"), ShortCode = "A7K92M", Pin = "1234", IsActive = false, UserId = null },
                new Tag { Id = 2, Guid = new Guid("c3a881e1-e17f-4422-901d-5baab2c792f9"), ShortCode = "B4X83N", Pin = "1234", IsActive = false, UserId = null },
                new Tag { Id = 3, Guid = new Guid("a9c14bc6-8d69-450f-90db-cd0811eef2a8"), ShortCode = "C6P59R", Pin = "1234", IsActive = false, UserId = null },
                new Tag { Id = 4, Guid = new Guid("ff9c0179-11ba-447f-859a-f4327ea6eeb4"), ShortCode = "D2T74W", Pin = "1234", IsActive = false, UserId = null },
                new Tag { Id = 5, Guid = new Guid("d2e5a781-bc5a-474c-83b0-6ef184a4f826"), ShortCode = "E8V36Y", Pin = "1234", IsActive = false, UserId = null }
            );
        }
    }
}
