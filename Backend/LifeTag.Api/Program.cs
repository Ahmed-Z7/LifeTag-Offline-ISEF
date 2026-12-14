using LifeTag.Api;
using LifeTag.Api.Middleware;
using LifeTag.Core.Interfaces;
using LifeTag.Infrastructure.Data;
using LifeTag.Infrastructure.Repositories;
using LifeTag.Service.Implementations;
using LifeTag.Infrastructure.Services;
using Microsoft.EntityFrameworkCore;
using FirebaseAdmin;
using Google.Apis.Auth.OAuth2;
using System.IO;

var builder = WebApplication.CreateBuilder(new WebApplicationOptions
{
    Args = args,
    // Always resolve wwwroot / db / firebase file next to the app, wherever it is launched from.
    ContentRootPath = AppContext.BaseDirectory.Contains(Path.Combine("bin", ""))
        ? Directory.GetCurrentDirectory()
        : AppContext.BaseDirectory
});

// Firebase is optional. Offline (ISEF) mode runs without it: the guardian app polls the API instead.
var firebasePath = Path.Combine(builder.Environment.ContentRootPath, "firebase-service-account.json");
if (File.Exists(firebasePath))
{
    FirebaseApp.Create(new AppOptions { Credential = GoogleCredential.FromFile(firebasePath) });
    Console.WriteLine("Firebase enabled: push notifications will be sent through FCM.");
}
else
{
    Console.WriteLine("Offline mode: no firebase-service-account.json, guardian alerts use local polling.");
}

builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

// DI Registrations
builder.Services.AddScoped<IUserRepository, UserRepository>();
builder.Services.AddScoped<IGuardianRepository, GuardianRepository>();
builder.Services.AddScoped<IUserProfileRepository, UserProfileRepository>();
builder.Services.AddScoped<ITagRepository, TagRepository>();
builder.Services.AddScoped<IEmergencyRepository, EmergencyRepository>();

builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IGuardianAuthService, GuardianAuthService>();
builder.Services.AddScoped<ITagService, TagService>();
builder.Services.AddScoped<IProfileService, ProfileService>();
builder.Services.AddScoped<IEmergencyService, EmergencyService>();
builder.Services.AddScoped<INotificationService, FcmNotificationService>();

// Database: SQLite file on this laptop (offline) or SQL Server (online), chosen in appsettings.json
var provider = builder.Configuration["Database:Provider"] ?? "Sqlite";
var useSqlite = provider.Equals("Sqlite", StringComparison.OrdinalIgnoreCase);
builder.Services.AddDbContext<LifeTagDbContext>(options =>
{
    if (useSqlite)
    {
        var cs = builder.Configuration.GetConnectionString("Sqlite") ?? "Data Source=lifetag-offline.db";
        options.UseSqlite(cs);
    }
    else
    {
        options.UseSqlServer(builder.Configuration.GetConnectionString("SqlServer"),
            b => b.MigrationsAssembly("LifeTag.Infrastructure"));
    }
});

builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowAll", policy => policy.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod());
});

var app = builder.Build();

// Create / upgrade the database and load the demo data on start-up
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<LifeTagDbContext>();
    if (useSqlite) db.Database.EnsureCreated();
    else db.Database.Migrate();

    if (builder.Configuration.GetValue("Database:SeedDemoData", true))
    {
        await DemoSeeder.SeedAsync(scope.ServiceProvider);
    }
}

app.UseMiddleware<ExceptionMiddleware>();

app.UseSwagger();
app.UseSwaggerUI();

app.UseCors("AllowAll");

// The React website is served by this same server (copied into wwwroot), so the
// bracelet QR codes and the API share one local address.
app.UseDefaultFiles();
app.UseStaticFiles();

app.UseAuthorization();
app.MapControllers();

app.MapGet("/api/health", () => Results.Ok(new { status = "ok", mode = useSqlite ? "offline" : "online" }));

// Demo helpers for the booth: the laptop's addresses and QR codes pointing at them (works offline)
app.MapGet("/api/demo/addresses", () => Results.Ok(NetworkInfo.GetLocalIPv4Addresses()));
app.MapGet("/api/demo/qr", (string text) =>
{
    using var generator = new QRCoder.QRCodeGenerator();
    using var data = generator.CreateQrCode(text, QRCoder.QRCodeGenerator.ECCLevel.M);
    var svg = new QRCoder.SvgQRCode(data).GetGraphic(10);
    return Results.Content(svg, "image/svg+xml");
});

// Any non-API, non-file path (e.g. /A7K92M from a bracelet QR) goes to the React app
app.MapFallbackToFile("index.html");

foreach (var ip in NetworkInfo.GetLocalIPv4Addresses())
{
    Console.WriteLine($"Life Tag is reachable at http://{ip}:5094  (bracelet demo: http://{ip}:5094/A7K92M)");
}

app.Run();
