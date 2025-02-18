using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class quitartablas : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "transacciones_pendientes_erp");

            migrationBuilder.DropTable(
                name: "tipos_transacciones");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "tipos_transacciones",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    descripcion = table.Column<string>(type: "nvarchar(max)", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_tipos_transacciones", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "transacciones_pendientes_erp",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_tipo = table.Column<int>(type: "int", nullable: false),
                    descripcion = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    id_processo = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    json = table.Column<string>(type: "nvarchar(max)", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_transacciones_pendientes_erp", x => x.id);
                    table.ForeignKey(
                        name: "FK_transacciones_pendientes_erp_tipos_transacciones_id_tipo",
                        column: x => x.id_tipo,
                        principalTable: "tipos_transacciones",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_transacciones_pendientes_erp_id_tipo",
                table: "transacciones_pendientes_erp",
                column: "id_tipo");
        }
    }
}
