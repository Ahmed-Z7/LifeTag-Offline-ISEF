using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace LifeTag.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddEmergencyMessages : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "EmergencyMessages",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    SessionId = table.Column<int>(type: "int", nullable: false),
                    SenderType = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    SenderName = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Content = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_EmergencyMessages", x => x.Id);
                    table.ForeignKey(
                        name: "FK_EmergencyMessages_EmergencySessions_SessionId",
                        column: x => x.SessionId,
                        principalTable: "EmergencySessions",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_EmergencySessions_GuardianId",
                table: "EmergencySessions",
                column: "GuardianId");

            migrationBuilder.CreateIndex(
                name: "IX_EmergencyMessages_SessionId",
                table: "EmergencyMessages",
                column: "SessionId");

            migrationBuilder.AddForeignKey(
                name: "FK_EmergencySessions_EmergencyGuardians_GuardianId",
                table: "EmergencySessions",
                column: "GuardianId",
                principalTable: "EmergencyGuardians",
                principalColumn: "Id");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_EmergencySessions_EmergencyGuardians_GuardianId",
                table: "EmergencySessions");

            migrationBuilder.DropTable(
                name: "EmergencyMessages");

            migrationBuilder.DropIndex(
                name: "IX_EmergencySessions_GuardianId",
                table: "EmergencySessions");
        }
    }
}
