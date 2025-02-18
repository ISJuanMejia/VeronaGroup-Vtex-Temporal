using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class cambiodatos1 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_variantes_productos_id_producto_ecommerce",
                table: "variantes");

            migrationBuilder.DropIndex(
                name: "IX_variantes_id_producto_ecommerce",
                table: "variantes");

            migrationBuilder.DropColumn(
                name: "sku",
                table: "productos");

            migrationBuilder.AlterColumn<string>(
                name: "id_producto_ecommerce",
                table: "variantes",
                type: "nvarchar(max)",
                nullable: true,
                oldClrType: typeof(int),
                oldType: "int");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AlterColumn<int>(
                name: "id_producto_ecommerce",
                table: "variantes",
                type: "int",
                nullable: false,
                defaultValue: 0,
                oldClrType: typeof(string),
                oldType: "nvarchar(max)",
                oldNullable: true);

            migrationBuilder.AddColumn<string>(
                name: "sku",
                table: "productos",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_variantes_id_producto_ecommerce",
                table: "variantes",
                column: "id_producto_ecommerce");

            migrationBuilder.AddForeignKey(
                name: "FK_variantes_productos_id_producto_ecommerce",
                table: "variantes",
                column: "id_producto_ecommerce",
                principalTable: "productos",
                principalColumn: "id",
                onDelete: ReferentialAction.Restrict);
        }
    }
}
