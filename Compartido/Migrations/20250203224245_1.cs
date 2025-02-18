using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class _1 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_guias_transportadoras_ordenes_id_orden",
                table: "guias_transportadoras");

            migrationBuilder.DropIndex(
                name: "IX_ordenes_id_orden",
                table: "ordenes");

            migrationBuilder.DropColumn(
                name: "remision",
                table: "guias_transportadoras");

            migrationBuilder.DropColumn(
                name: "rotulo",
                table: "guias_transportadoras");

            migrationBuilder.RenameColumn(
                name: "url",
                table: "guias_transportadoras",
                newName: "guia_obj");

            migrationBuilder.AlterColumn<string>(
                name: "descripcion",
                table: "transportadoras",
                type: "nvarchar(max)",
                nullable: true,
                oldClrType: typeof(string),
                oldType: "nvarchar(max)");

            migrationBuilder.AlterColumn<string>(
                name: "id_orden",
                table: "ordenes",
                type: "nvarchar(450)",
                nullable: false,
                defaultValue: "",
                oldClrType: typeof(string),
                oldType: "nvarchar(450)",
                oldNullable: true);

            migrationBuilder.AlterColumn<string>(
                name: "id_orden",
                table: "guias_transportadoras",
                type: "nvarchar(450)",
                nullable: true,
                oldClrType: typeof(int),
                oldType: "int");

            migrationBuilder.AddColumn<int>(
                name: "intentos",
                table: "guias_transportadoras",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddUniqueConstraint(
                name: "AK_ordenes_id_orden",
                table: "ordenes",
                column: "id_orden");

            migrationBuilder.CreateIndex(
                name: "IX_ordenes_id_orden",
                table: "ordenes",
                column: "id_orden",
                unique: true);

            migrationBuilder.AddForeignKey(
                name: "FK_guias_transportadoras_ordenes_id_orden",
                table: "guias_transportadoras",
                column: "id_orden",
                principalTable: "ordenes",
                principalColumn: "id_orden",
                onDelete: ReferentialAction.Cascade);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_guias_transportadoras_ordenes_id_orden",
                table: "guias_transportadoras");

            migrationBuilder.DropUniqueConstraint(
                name: "AK_ordenes_id_orden",
                table: "ordenes");

            migrationBuilder.DropIndex(
                name: "IX_ordenes_id_orden",
                table: "ordenes");

            migrationBuilder.DropColumn(
                name: "intentos",
                table: "guias_transportadoras");

            migrationBuilder.RenameColumn(
                name: "guia_obj",
                table: "guias_transportadoras",
                newName: "url");

            migrationBuilder.AlterColumn<string>(
                name: "descripcion",
                table: "transportadoras",
                type: "nvarchar(max)",
                nullable: false,
                defaultValue: "",
                oldClrType: typeof(string),
                oldType: "nvarchar(max)",
                oldNullable: true);

            migrationBuilder.AlterColumn<string>(
                name: "id_orden",
                table: "ordenes",
                type: "nvarchar(450)",
                nullable: true,
                oldClrType: typeof(string),
                oldType: "nvarchar(450)");

            migrationBuilder.AlterColumn<int>(
                name: "id_orden",
                table: "guias_transportadoras",
                type: "int",
                nullable: false,
                defaultValue: 0,
                oldClrType: typeof(string),
                oldType: "nvarchar(450)",
                oldNullable: true);

            migrationBuilder.AddColumn<string>(
                name: "remision",
                table: "guias_transportadoras",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "rotulo",
                table: "guias_transportadoras",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_ordenes_id_orden",
                table: "ordenes",
                column: "id_orden",
                unique: true,
                filter: "[id_orden] IS NOT NULL");

            migrationBuilder.AddForeignKey(
                name: "FK_guias_transportadoras_ordenes_id_orden",
                table: "guias_transportadoras",
                column: "id_orden",
                principalTable: "ordenes",
                principalColumn: "id",
                onDelete: ReferentialAction.Cascade);
        }
    }
}
