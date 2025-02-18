using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class camposproductos : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "referencia_producto_erp",
                table: "productos",
                newName: "sku");

            migrationBuilder.AddColumn<string>(
                name: "barcode",
                table: "productos",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "barcode",
                table: "productos");

            migrationBuilder.RenameColumn(
                name: "sku",
                table: "productos",
                newName: "referencia_producto_erp");
        }
    }
}
