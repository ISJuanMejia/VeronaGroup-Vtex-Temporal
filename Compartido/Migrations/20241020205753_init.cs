using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Compartido.Migrations
{
    /// <inheritdoc />
    public partial class init : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "ecommerce",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    descripcion = table.Column<string>(type: "nvarchar(max)", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_ecommerce", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "estados_ordenes",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_estado = table.Column<int>(type: "int", nullable: false),
                    descripcion = table.Column<string>(type: "nvarchar(max)", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_estados_ordenes", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "transportadoras",
                columns: table => new
                {
                    id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    descripcion = table.Column<string>(type: "nvarchar(max)", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_transportadoras", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "tiendas",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_ecommerce = table.Column<int>(type: "int", nullable: false),
                    descripcion = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    direccion = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    ciudad = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    telefono = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    Ecommerceid = table.Column<int>(type: "int", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_tiendas", x => x.id);
                    table.ForeignKey(
                        name: "FK_tiendas_ecommerce_Ecommerceid",
                        column: x => x.Ecommerceid,
                        principalTable: "ecommerce",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "ordenes",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_ecommerce = table.Column<int>(type: "int", nullable: false),
                    id_tienda = table.Column<int>(type: "int", nullable: false),
                    id_orden = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    id_estado = table.Column<int>(type: "int", nullable: true),
                    orden_obj = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    fecha_creacion = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_ordenes", x => x.id);
                    table.ForeignKey(
                        name: "FK_ordenes_ecommerce_id_ecommerce",
                        column: x => x.id_ecommerce,
                        principalTable: "ecommerce",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_ordenes_estados_ordenes_id_estado",
                        column: x => x.id_estado,
                        principalTable: "estados_ordenes",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_ordenes_tiendas_id_tienda",
                        column: x => x.id_tienda,
                        principalTable: "tiendas",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "productos",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_tienda = table.Column<int>(type: "int", nullable: false),
                    referencia_producto_erp = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    id_producto_ecommerce = table.Column<int>(type: "int", nullable: false),
                    producto_obj = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    sincronizado = table.Column<bool>(type: "bit", nullable: true),
                    fecha_sincronizacion = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_productos", x => x.id);
                    table.ForeignKey(
                        name: "FK_productos_tiendas_id_tienda",
                        column: x => x.id_tienda,
                        principalTable: "tiendas",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "guias_transportadoras",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_orden = table.Column<int>(type: "int", nullable: false),
                    id_transportadora = table.Column<long>(type: "bigint", nullable: false),
                    guia = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    url = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    rotulo = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    remision = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    fecha_creacion = table.Column<DateTime>(type: "datetime2", nullable: true),
                    Transportadoraid = table.Column<long>(type: "bigint", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_guias_transportadoras", x => x.id);
                    table.ForeignKey(
                        name: "FK_guias_transportadoras_ordenes_id_orden",
                        column: x => x.id_orden,
                        principalTable: "ordenes",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_guias_transportadoras_transportadoras_Transportadoraid",
                        column: x => x.Transportadoraid,
                        principalTable: "transportadoras",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "especificaciones_productos",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_producto = table.Column<int>(type: "int", nullable: false),
                    id_producto_ecommerce = table.Column<int>(type: "int", nullable: false),
                    especificacione_obj = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    sincronizado = table.Column<bool>(type: "bit", nullable: true),
                    fecha_sincronizacion = table.Column<DateTime>(type: "datetime2", nullable: true),
                    Productoid = table.Column<int>(type: "int", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_especificaciones_productos", x => x.id);
                    table.ForeignKey(
                        name: "FK_especificaciones_productos_productos_Productoid",
                        column: x => x.Productoid,
                        principalTable: "productos",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "variantes",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_producto_ecommerce = table.Column<int>(type: "int", nullable: false),
                    id_variante_ecommerce = table.Column<int>(type: "int", nullable: false),
                    sku_erp = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    variante_obj = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    sincronizado = table.Column<bool>(type: "bit", nullable: true),
                    fecha_sincronizacion = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_variantes", x => x.id);
                    table.ForeignKey(
                        name: "FK_variantes_productos_id_producto_ecommerce",
                        column: x => x.id_producto_ecommerce,
                        principalTable: "productos",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "especificaciones_variantes",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_variante = table.Column<int>(type: "int", nullable: false),
                    id_variante_ecommerce = table.Column<int>(type: "int", nullable: false),
                    especificacion_obj = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    sincronizado = table.Column<bool>(type: "bit", nullable: true),
                    fecha_sincronizacion = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_especificaciones_variantes", x => x.id);
                    table.ForeignKey(
                        name: "FK_especificaciones_variantes_variantes_id_variante",
                        column: x => x.id_variante,
                        principalTable: "variantes",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "inventarios",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_variante = table.Column<int>(type: "int", nullable: false),
                    id_variante_ecommerce = table.Column<int>(type: "int", nullable: false),
                    sku_erp = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    inventario_obj = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    sincronizado = table.Column<bool>(type: "bit", nullable: true),
                    fecha_sincronizacion = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_inventarios", x => x.id);
                    table.ForeignKey(
                        name: "FK_inventarios_variantes_id_variante",
                        column: x => x.id_variante,
                        principalTable: "variantes",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "precios",
                columns: table => new
                {
                    id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    id_variante = table.Column<int>(type: "int", nullable: false),
                    id_variante_ecommerce = table.Column<int>(type: "int", nullable: false),
                    sku_erp = table.Column<int>(type: "int", nullable: false),
                    precio_obj = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    sincronizado = table.Column<bool>(type: "bit", nullable: true),
                    fecha_sincronizacion = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_precios", x => x.id);
                    table.ForeignKey(
                        name: "FK_precios_variantes_id_variante",
                        column: x => x.id_variante,
                        principalTable: "variantes",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_especificaciones_productos_Productoid",
                table: "especificaciones_productos",
                column: "Productoid");

            migrationBuilder.CreateIndex(
                name: "IX_especificaciones_variantes_id_variante",
                table: "especificaciones_variantes",
                column: "id_variante");

            migrationBuilder.CreateIndex(
                name: "IX_guias_transportadoras_id_orden",
                table: "guias_transportadoras",
                column: "id_orden");

            migrationBuilder.CreateIndex(
                name: "IX_guias_transportadoras_Transportadoraid",
                table: "guias_transportadoras",
                column: "Transportadoraid");

            migrationBuilder.CreateIndex(
                name: "IX_inventarios_id_variante",
                table: "inventarios",
                column: "id_variante");

            migrationBuilder.CreateIndex(
                name: "IX_ordenes_id_ecommerce",
                table: "ordenes",
                column: "id_ecommerce");

            migrationBuilder.CreateIndex(
                name: "IX_ordenes_id_estado",
                table: "ordenes",
                column: "id_estado");

            migrationBuilder.CreateIndex(
                name: "IX_ordenes_id_tienda",
                table: "ordenes",
                column: "id_tienda");

            migrationBuilder.CreateIndex(
                name: "IX_precios_id_variante",
                table: "precios",
                column: "id_variante");

            migrationBuilder.CreateIndex(
                name: "IX_productos_id_tienda",
                table: "productos",
                column: "id_tienda");

            migrationBuilder.CreateIndex(
                name: "IX_tiendas_Ecommerceid",
                table: "tiendas",
                column: "Ecommerceid");

            migrationBuilder.CreateIndex(
                name: "IX_variantes_id_producto_ecommerce",
                table: "variantes",
                column: "id_producto_ecommerce");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "especificaciones_productos");

            migrationBuilder.DropTable(
                name: "especificaciones_variantes");

            migrationBuilder.DropTable(
                name: "guias_transportadoras");

            migrationBuilder.DropTable(
                name: "inventarios");

            migrationBuilder.DropTable(
                name: "precios");

            migrationBuilder.DropTable(
                name: "ordenes");

            migrationBuilder.DropTable(
                name: "transportadoras");

            migrationBuilder.DropTable(
                name: "variantes");

            migrationBuilder.DropTable(
                name: "estados_ordenes");

            migrationBuilder.DropTable(
                name: "productos");

            migrationBuilder.DropTable(
                name: "tiendas");

            migrationBuilder.DropTable(
                name: "ecommerce");
        }
    }
}
