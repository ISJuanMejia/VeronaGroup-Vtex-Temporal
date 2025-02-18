using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class cambiodenombrecantidadalocation3 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "id_location",
                table: "inventarios");

            migrationBuilder.AddColumn<string>(
                name: "bodega",
                table: "inventarios",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "bodega",
                table: "inventarios");

            migrationBuilder.AddColumn<long>(
                name: "id_location",
                table: "inventarios",
                type: "bigint",
                nullable: false,
                defaultValue: 0L);
        }
    }
}
