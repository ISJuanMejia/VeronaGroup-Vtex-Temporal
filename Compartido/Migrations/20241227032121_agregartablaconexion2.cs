using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class agregartablaconexion2 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "contrasena",
                table: "conexiones");

            migrationBuilder.DropColumn(
                name: "dns_servidor",
                table: "conexiones");

            migrationBuilder.DropColumn(
                name: "nombre_base_datos",
                table: "conexiones");

            migrationBuilder.RenameColumn(
                name: "usuario",
                table: "conexiones",
                newName: "cadena_conexion");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "cadena_conexion",
                table: "conexiones",
                newName: "usuario");

            migrationBuilder.AddColumn<string>(
                name: "contrasena",
                table: "conexiones",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "dns_servidor",
                table: "conexiones",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "nombre_base_datos",
                table: "conexiones",
                type: "nvarchar(max)",
                nullable: true);
        }
    }
}
