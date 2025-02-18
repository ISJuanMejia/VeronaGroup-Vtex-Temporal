using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class agregartablaconexion1 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "base_datos",
                table: "conexiones",
                newName: "nombre_base_datos");

            migrationBuilder.AddColumn<string>(
                name: "dns_servidor",
                table: "conexiones",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "dns_servidor",
                table: "conexiones");

            migrationBuilder.RenameColumn(
                name: "nombre_base_datos",
                table: "conexiones",
                newName: "base_datos");
        }
    }
}
