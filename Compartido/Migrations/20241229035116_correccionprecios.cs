using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class correccionprecios : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_precios_variantes_id_variante",
                table: "precios");

            migrationBuilder.DropIndex(
                name: "IX_precios_id_variante",
                table: "precios");

            migrationBuilder.DropColumn(
                name: "id_variante_ecommerce",
                table: "precios");

            migrationBuilder.AlterColumn<string>(
                name: "sku_erp",
                table: "precios",
                type: "nvarchar(max)",
                nullable: true,
                oldClrType: typeof(int),
                oldType: "int");

            migrationBuilder.AlterColumn<long>(
                name: "id_variante",
                table: "precios",
                type: "bigint",
                nullable: false,
                oldClrType: typeof(int),
                oldType: "int");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AlterColumn<int>(
                name: "sku_erp",
                table: "precios",
                type: "int",
                nullable: false,
                defaultValue: 0,
                oldClrType: typeof(string),
                oldType: "nvarchar(max)",
                oldNullable: true);

            migrationBuilder.AlterColumn<int>(
                name: "id_variante",
                table: "precios",
                type: "int",
                nullable: false,
                oldClrType: typeof(long),
                oldType: "bigint");

            migrationBuilder.AddColumn<int>(
                name: "id_variante_ecommerce",
                table: "precios",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.CreateIndex(
                name: "IX_precios_id_variante",
                table: "precios",
                column: "id_variante");

            migrationBuilder.AddForeignKey(
                name: "FK_precios_variantes_id_variante",
                table: "precios",
                column: "id_variante",
                principalTable: "variantes",
                principalColumn: "id",
                onDelete: ReferentialAction.Cascade);
        }
    }
}
