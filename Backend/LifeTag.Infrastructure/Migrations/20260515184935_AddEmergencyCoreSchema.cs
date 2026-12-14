using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace LifeTag.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddEmergencyCoreSchema : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "EmergencyGuardianId",
                table: "Tags",
                type: "int",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "EmergencyGuardians",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    FullName = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Email = table.Column<string>(type: "nvarchar(256)", maxLength: 256, nullable: false),
                    PasswordHash = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    FcmToken = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_EmergencyGuardians", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "EmergencySessions",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    TagId = table.Column<int>(type: "int", nullable: false),
                    GuardianId = table.Column<int>(type: "int", nullable: true),
                    Latitude = table.Column<decimal>(type: "decimal(18,10)", precision: 18, scale: 10, nullable: false),
                    Longitude = table.Column<decimal>(type: "decimal(18,10)", precision: 18, scale: 10, nullable: false),
                    Status = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    AcknowledgedAt = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_EmergencySessions", x => x.Id);
                    table.ForeignKey(
                        name: "FK_EmergencySessions_Tags_TagId",
                        column: x => x.TagId,
                        principalTable: "Tags",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 1,
                column: "EmergencyGuardianId",
                value: null);

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 2,
                column: "EmergencyGuardianId",
                value: null);

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 3,
                column: "EmergencyGuardianId",
                value: null);

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 4,
                column: "EmergencyGuardianId",
                value: null);

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 5,
                column: "EmergencyGuardianId",
                value: null);

            migrationBuilder.CreateIndex(
                name: "IX_Tags_EmergencyGuardianId",
                table: "Tags",
                column: "EmergencyGuardianId",
                unique: true,
                filter: "[EmergencyGuardianId] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_EmergencyGuardians_Email",
                table: "EmergencyGuardians",
                column: "Email",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_EmergencySessions_TagId",
                table: "EmergencySessions",
                column: "TagId");

            migrationBuilder.AddForeignKey(
                name: "FK_Tags_EmergencyGuardians_EmergencyGuardianId",
                table: "Tags",
                column: "EmergencyGuardianId",
                principalTable: "EmergencyGuardians",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Tags_EmergencyGuardians_EmergencyGuardianId",
                table: "Tags");

            migrationBuilder.DropTable(
                name: "EmergencyGuardians");

            migrationBuilder.DropTable(
                name: "EmergencySessions");

            migrationBuilder.DropIndex(
                name: "IX_Tags_EmergencyGuardianId",
                table: "Tags");

            migrationBuilder.DropColumn(
                name: "EmergencyGuardianId",
                table: "Tags");
        }
    }
}
