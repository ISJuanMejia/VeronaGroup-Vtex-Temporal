using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class relacionVariantes : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_especificaciones_variantes_variantes_id_variante",
                table: "especificaciones_variantes");

            migrationBuilder.DropIndex(
                name: "IX_especificaciones_variantes_id_variante",
                table: "especificaciones_variantes");

            migrationBuilder.DropColumn(
                name: "id_producto_ecommerce",
                table: "variantes");

            migrationBuilder.DropColumn(
                name: "id_variante_ecommerce",
                table: "variantes");

            migrationBuilder.RenameColumn(
                name: "id_producto_ecommerce",
                table: "productos",
                newName: "id_producto");

            migrationBuilder.AddColumn<long>(
                name: "id_producto",
                table: "variantes",
                type: "bigint",
                nullable: false,
                defaultValue: 0L);

            migrationBuilder.AddColumn<long>(
                name: "id_variante",
                table: "variantes",
                type: "bigint",
                nullable: false,
                defaultValue: 0L);

            migrationBuilder.AddUniqueConstraint(
                name: "AK_productos_id_producto",
                table: "productos",
                column: "id_producto");

            migrationBuilder.CreateIndex(
                name: "IX_variantes_id_producto",
                table: "variantes",
                column: "id_producto");

            migrationBuilder.AddForeignKey(
                name: "FK_variantes_productos_id_producto",
                table: "variantes",
                column: "id_producto",
                principalTable: "productos",
                principalColumn: "id_producto",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_variantes_productos_id_producto",
                table: "variantes");

            migrationBuilder.DropIndex(
                name: "IX_variantes_id_producto",
                table: "variantes");

            migrationBuilder.DropUniqueConstraint(
                name: "AK_productos_id_producto",
                table: "productos");

            migrationBuilder.DropColumn(
                name: "id_producto",
                table: "variantes");

            migrationBuilder.DropColumn(
                name: "id_variante",
                table: "variantes");

            migrationBuilder.RenameColumn(
                name: "id_producto",
                table: "productos",
                newName: "id_producto_ecommerce");

            migrationBuilder.AddColumn<string>(
                name: "id_producto_ecommerce",
                table: "variantes",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "id_variante_ecommerce",
                table: "variantes",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.CreateIndex(
                name: "IX_especificaciones_variantes_id_variante",
                table: "especificaciones_variantes",
                column: "id_variante");

            migrationBuilder.AddForeignKey(
                name: "FK_especificaciones_variantes_variantes_id_variante",
                table: "especificaciones_variantes",
                column: "id_variante",
                principalTable: "variantes",
                principalColumn: "id",
                onDelete: ReferentialAction.Cascade);
        }
    }
}
