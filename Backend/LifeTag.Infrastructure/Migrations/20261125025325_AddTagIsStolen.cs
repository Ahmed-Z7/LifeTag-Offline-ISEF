using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace LifeTag.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddTagIsStolen : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "IsStolen",
                table: "Tags",
                type: "bit",
                nullable: false,
                defaultValue: false);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "IsStolen",
                table: "Tags");
        }
    }
}
