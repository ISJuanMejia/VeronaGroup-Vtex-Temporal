using Compartido.Entidades;
using Compartido.Entidades.BaseDatosCliente;
using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations.Schema;

public class AppDbContext : DbContext
{
    //private readonly IHttpContextAccessor _httpContextAccessor;
    //public DbContextOptions<AppDbContext> Options { get; }
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options)
    { }
    public DbSet<Ecommerce> ecommerce { get; set; }
    public DbSet<EspecificacionesProductos> especificaciones_productos { get; set; }
    public DbSet<EspecificacionesVariantes> especificaciones_variantes { get; set; }
    public DbSet<EstadosOrdenes> estados_ordenes { get; set; }
    public DbSet<GuiasTransportadoras> guias_transportadoras { get; set; }
    public DbSet<Inventarios> inventarios { get; set; }
    public DbSet<Ordenes> ordenes { get; set; }
    public DbSet<Precios> precios { get; set; }
    public DbSet<Productos> productos { get; set; }
    public DbSet<Tiendas> tiendas { get; set; }
    public DbSet<Transportadoras> transportadoras { get; set; }
    public DbSet<Variantes> variantes { get; set; }
    public DbSet<LocacionesErp> locaciones_erp { get; set; }
    public DbSet<InventarioBodegaEcommerce> inventario_bodega_ecommerce { get; set; }
    public DbSet<Conexiones> conexiones { get; set; }
    public DbSet<TransaccionesOrdenes> transacciones_ordenes { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {

        modelBuilder.Entity<Ordenes>()
       .HasOne(o => o.Ecommerce)
       .WithMany()
       .HasForeignKey(o => o.id_ecommerce)
       .OnDelete(DeleteBehavior.Restrict); // Cambiado a Restrict

        modelBuilder.Entity<Ordenes>()
            .HasOne(o => o.Tienda)
            .WithMany(t => t.Ordenes)
            .HasForeignKey(o => o.id_tienda)
            .OnDelete(DeleteBehavior.Restrict); // Cambiado a Restrict

        modelBuilder.Entity<Ordenes>()
            .HasOne(o => o.Estado)
            .WithMany(e => e.Ordenes)
            .HasForeignKey(o => o.id_estado)
            .OnDelete(DeleteBehavior.Restrict); // Mantener Restrict o cambiar a NoAction según sea necesario

        modelBuilder.Entity<Productos>()
            .HasOne(p => p.Tienda)
            .WithMany(t => t.Productos)
            .HasForeignKey(p => p.id_tienda)
            .OnDelete(DeleteBehavior.Cascade); // Mantener Cascade si es necesario

        modelBuilder.Entity<Ordenes>(entity =>
        {
            entity.HasIndex(e => e.id_orden)
                  .IsUnique();
        });

        //modelBuilder.Entity<Productos>(entity =>
        //{
        //	entity.HasKey(e => e.id); 
        //	entity.Property(e => e.sku)
        //		  .IsRequired() 
        //		  .HasMaxLength(300); 
        //	// Configura el índice único
        //	entity.HasIndex(e => e.sku)
        //		  .IsUnique();
        //});


        modelBuilder.Entity<GuiasTransportadoras>()
            .HasOne(g => g.Orden)
            .WithMany(o => o.GuiasTransportadoras)
            .HasPrincipalKey(e => e.id_orden)
            .HasForeignKey(g => g.id_orden)
            .OnDelete(DeleteBehavior.Cascade); // Mantener Cascade si es necesario

        modelBuilder.Entity<Variantes>()
            .HasOne(v => v.Producto)
            .WithMany(p => p.Variantes)
            .HasForeignKey(v => v.id_producto)
            .HasPrincipalKey(x=>x.id_producto)
            .OnDelete(DeleteBehavior.Restrict); // Cambiar a Restrict

        //modelBuilder.Entity<Inventarios>()
        //    .HasOne(i => i.Variante)
        //    .WithMany(v => v.Inventarios)
        //    .HasForeignKey(i => i.id_variante)
        //    .OnDelete(DeleteBehavior.Cascade); // Mantener Cascade si es necesario

        //modelBuilder.Entity<Precios>()
        //    .HasOne(p => p.Variante)
        //    .WithMany(v => v.Precios)
        //    .HasForeignKey(p => p.id_variante)
        //    .OnDelete(DeleteBehavior.Cascade); // Mantener Cascade si es necesario

        //modelBuilder.Entity<EspecificacionesVariantes>()
        //    .HasOne(e => e.Variante)
        //    .WithMany(v => v.Especificaciones)
        //    .HasForeignKey(e => e.id_variante)
        //    .OnDelete(DeleteBehavior.Cascade); // Mantener Cascade si es necesario

        base.OnModelCreating(modelBuilder);
    }
}
