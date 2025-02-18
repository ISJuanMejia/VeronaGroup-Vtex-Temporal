using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class cambiocantidad : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "id_variante_ecommerce",
                table: "inventarios",
                newName: "cantidad");

            migrationBuilder.AlterColumn<string>(
                name: "sku_erp",
                table: "inventarios",
                type: "nvarchar(max)",
                nullable: true,
                oldClrType: typeof(string),
                oldType: "nvarchar(max)");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "cantidad",
                table: "inventarios",
                newName: "id_variante_ecommerce");

            migrationBuilder.AlterColumn<string>(
                name: "sku_erp",
                table: "inventarios",
                type: "nvarchar(max)",
                nullable: false,
                defaultValue: "",
                oldClrType: typeof(string),
                oldType: "nvarchar(max)",
                oldNullable: true);
        }
    }
}
