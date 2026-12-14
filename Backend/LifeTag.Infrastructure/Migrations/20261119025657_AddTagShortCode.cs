using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace LifeTag.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddTagShortCode : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "ShortCode",
                table: "Tags",
                type: "nvarchar(16)",
                maxLength: 16,
                nullable: false,
                defaultValue: "");

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 1,
                column: "ShortCode",
                value: "A7K92M");

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 2,
                column: "ShortCode",
                value: "B4X83N");

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 3,
                column: "ShortCode",
                value: "C6P59R");

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 4,
                column: "ShortCode",
                value: "D2T74W");

            migrationBuilder.UpdateData(
                table: "Tags",
                keyColumn: "Id",
                keyValue: 5,
                column: "ShortCode",
                value: "E8V36Y");

            migrationBuilder.Sql(
                "UPDATE [Tags] SET [ShortCode] = UPPER(LEFT(REPLACE(CONVERT(varchar(36), [Guid]), '-', ''), 6)) WHERE [ShortCode] = '';");

            migrationBuilder.CreateIndex(
                name: "IX_Tags_ShortCode",
                table: "Tags",
                column: "ShortCode",
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_Tags_ShortCode",
                table: "Tags");

            migrationBuilder.DropColumn(
                name: "ShortCode",
                table: "Tags");
        }
    }
}
