using Compartido.Entidades.BaseDatosCliente;
using Compartido.Repositorio;
using EFCore.BulkExtensions;
using Microsoft.EntityFrameworkCore;
namespace Compartido.UnidadTrabajo
{
    public class UnitOfWork : IDisposable
    {
        private readonly AppDbContext _context;
        private IRepository<Ecommerce> _ecommerceRepository;
        private IRepository<EspecificacionesProductos> _especificacionesProductosRepository;
        private IRepository<EspecificacionesVariantes> _especificacionesVariantesRepository;
        private IRepository<EstadosOrdenes> _estadosOrdenesRepository;
        private IRepository<GuiasTransportadoras> _guiasTransportadorasRepository;
        private IRepository<Inventarios> _inventariosRepository;
        private IRepository<Ordenes> _ordenesRepository;
        private IRepository<Precios> _preciosRepository;
        private IRepository<Productos> _productosRepository;
        private IRepository<Tiendas> _tiendasRepository;
        private IRepository<Transportadoras> _transportadorasRepository;
        private IRepository<Variantes> _variantesRepository;
        private IRepository<InventarioBodegaEcommerce> _inventarioBodegaEcommerceRepository;
        private IRepository<Conexiones> _conexionesRepository;
        private IRepository<TransaccionesOrdenes> _transaccionesOrdenesRepository;
#pragma warning disable CS8618
        public UnitOfWork(AppDbContext context)
#pragma warning restore CS8618
        {
            _context = context;
        }
        public IRepository<TransaccionesOrdenes> transaccionesOrdenes
        {
            get { return _transaccionesOrdenesRepository ??= new Repository<TransaccionesOrdenes>(_context); }
        }
        public IRepository<InventarioBodegaEcommerce> inventarioBodegaEcommerce
        {
            get { return _inventarioBodegaEcommerceRepository ??= new Repository<InventarioBodegaEcommerce>(_context); }
        }
        public IRepository<Conexiones> conexiones
		{
			get { return _conexionesRepository ??= new Repository<Conexiones>(_context); }
		}
		public IRepository<Ecommerce> ecommerce
        {
            get { return _ecommerceRepository ??= new Repository<Ecommerce>(_context); }
        }

        public IRepository<EspecificacionesProductos> especificacionesProductos
        {
            get { return _especificacionesProductosRepository ??= new Repository<EspecificacionesProductos>(_context); }
        }

        public IRepository<EspecificacionesVariantes> especificacionesVariantes
        {
            get { return _especificacionesVariantesRepository ??= new Repository<EspecificacionesVariantes>(_context); }
        }

        public IRepository<EstadosOrdenes> estadosOrdenes
        {
            get { return _estadosOrdenesRepository ??= new Repository<EstadosOrdenes>(_context); }
        }
        public IRepository<GuiasTransportadoras> guiasTransportadoras
        {
            get { return _guiasTransportadorasRepository ??= new Repository<GuiasTransportadoras>(_context); }
        }
        public IRepository<Inventarios> inventarios
        {
            get { return _inventariosRepository ??= new Repository<Inventarios>(_context); }
        }
        public IRepository<Ordenes> ordenes
        {
            get { return _ordenesRepository ??= new Repository<Ordenes>(_context); }
        }
        public IRepository<Precios> precios
        {
            get { return _preciosRepository ??= new Repository<Precios>(_context); }
        }
        public IRepository<Productos> productos
        {
            get { return _productosRepository ??= new Repository<Productos>(_context); }
        }
        public IRepository<Tiendas> tiendas
        {
            get { return _tiendasRepository ??= new Repository<Tiendas>(_context); }
        }
        public IRepository<Transportadoras> transportadoras
        {
            get { return _transportadorasRepository ??= new Repository<Transportadoras>(_context); }
        }
        public IRepository<Variantes> variantes
        {
            get { return _variantesRepository ??= new Repository<Variantes>(_context); }
        }
        public async Task<int> SaveChangesAsync()
        {
            return await _context.SaveChangesAsync();
        }


        public void Dispose()
        {
            _context.Dispose();
        }
        public async Task ExecuteTransactionAsync(Func<Task> action)
        {
            using (var transaction = await _context.Database.BeginTransactionAsync())
            {
                try
                {

                    await action();
                    await _context.SaveChangesAsync();
                    await transaction.CommitAsync();
                }
                catch (Exception)
                {
                    await transaction.RollbackAsync();
                    throw;
                }
            }
        }

        public async Task BulkInsert<T>(List<T> entities) where T : class
        {
           await _context.BulkInsertAsync<T>(entities);
        }

        public async Task TruncateTable<T>()
        {
            var entityType = _context.Model.FindEntityType(typeof(T));
            var query = $"truncate table {entityType!.GetTableName()!}";
            await _context.Database.ExecuteSqlRawAsync(query);
        }
        public async Task DeleteTable<T>()
        {
            var entityType = _context.Model.FindEntityType(typeof(T));
            var query = $"delete {entityType!.GetTableName()!}";
            await _context.Database.ExecuteSqlRawAsync(query);
        }

        public string GetConnectionString()
        {
            return _context.Database.GetDbConnection().ConnectionString;
        }
        public AppDbContext DbContext => _context;
    }
}
