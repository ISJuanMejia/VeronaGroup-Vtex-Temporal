using Compartido.Datos;
using Compartido.UnidadTrabajo;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Shopify.Satelite;

namespace InterfazConsola
{
    public class Program
    {
        public static void Main(string[] args)
        {
            // Crear el host y los servicios
            var host = CreateHostBuilder(args).Build();
            using var scope = host.Services.CreateScope();
            var dbContext = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var services = scope.ServiceProvider;

            try
            {
                // Obtener la clase App inyectada y ejecutar la lógica principal
                var app = services.GetRequiredService<App>();
                app.Run(args).Wait();
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error: {ex.Message}");
            }
        }

        static IHostBuilder CreateHostBuilder(string[] args) =>
             Host.CreateDefaultBuilder(args)
                 .ConfigureServices((context, services) =>
                 {
                     // Registrar el DbContext con la cadena de conexión
                     services.AddDbContext<AppDbContext>(options =>
                     options.UseSqlServer(Connection.conn));
                     services.AddScoped<UnitOfWork>();
                     services.AddScoped<App>();
                 });
    }
}