using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class cambiorelacion : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_inventarios_variantes_id_variante",
                table: "inventarios");

            migrationBuilder.DropIndex(
                name: "IX_inventarios_id_variante",
                table: "inventarios");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateIndex(
                name: "IX_inventarios_id_variante",
                table: "inventarios",
                column: "id_variante");

            migrationBuilder.AddForeignKey(
                name: "FK_inventarios_variantes_id_variante",
                table: "inventarios",
                column: "id_variante",
                principalTable: "variantes",
                principalColumn: "id",
                onDelete: ReferentialAction.Cascade);
        }
    }
}
