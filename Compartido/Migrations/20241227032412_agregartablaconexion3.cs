using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class agregartablaconexion3 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "base_datos",
                table: "conexiones",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "base_datos",
                table: "conexiones");
        }
    }
}
