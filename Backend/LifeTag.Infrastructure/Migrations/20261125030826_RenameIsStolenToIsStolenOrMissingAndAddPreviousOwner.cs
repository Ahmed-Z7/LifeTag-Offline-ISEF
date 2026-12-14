using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace LifeTag.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class RenameIsStolenToIsStolenOrMissingAndAddPreviousOwner : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "IsStolen",
                table: "Tags",
                newName: "IsStolenOrMissing");

            migrationBuilder.AddColumn<int>(
                name: "PreviousOwnerUserId",
                table: "Tags",
                type: "int",
                nullable: true);

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 1,
                column: "PreviousOwnerUserId",
                value: null);

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 2,
                column: "PreviousOwnerUserId",
                value: null);

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 3,
                column: "PreviousOwnerUserId",
                value: null);

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 4,
                column: "PreviousOwnerUserId",
                value: null);

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 5,
                column: "PreviousOwnerUserId",
                value: null);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "PreviousOwnerUserId",
                table: "Tags");

            migrationBuilder.RenameColumn(
                name: "IsStolenOrMissing",
                table: "Tags",
                newName: "IsStolen");
        }
    }
}
