using Compartido.Entidades.BaseDatosCliente;
using Compartido.UnidadTrabajo;
using Microsoft.AspNetCore.Mvc;
using Shopify.Escuchador.Services;
using System.Text.Json;
namespace DidiFood.Escuchador.Controllers
{
    [Route("api/listener")]
    [ApiController]
    public class ListenerController : ControllerBase
    {
        private readonly UnitOfWork _unidadTrabajo;
        private readonly IWebHostEnvironment _environment;
        private readonly FileService _fileService;

        public ListenerController(UnitOfWork unitOfWork, IWebHostEnvironment environment, FileService fileService)
        {
            _unidadTrabajo = unitOfWork;
            _environment = environment;
            _fileService = fileService;
        }

        [HttpPost("receiveOrders")]
        public async Task<IActionResult> Post()
        {
            try
            {
                using StreamReader stream = new StreamReader(Request.Body);
                var data = await stream.ReadToEndAsync();
                _fileService.CreateFileInRoot("Orders", data);
                using (JsonDocument doc = JsonDocument.Parse(data))
                {
                    JsonElement root = doc.RootElement;

                    // Valida si el JSON contiene la propiedad "id"
                    if (root.TryGetProperty("name", out JsonElement idElement))
                    {
                        _unidadTrabajo.DbContext.ChangeTracker.Clear();
                        string orderId = idElement.GetRawText(); // Usa GetRawText para IDs largos
                        var orden =await _unidadTrabajo.ordenes.WhereAsync(x => x.id_orden == orderId);
                        if (!orden.Any())
                        {
                            var order = new Ordenes
                            {
                                id_ecommerce = 1,
                                id_tienda = 1,
                                id_estado = 1,
                                fecha_creacion = DateTime.Now,
                                id_orden = orderId.Replace("\"", ""),
                                orden_obj = data, // Guarda el JSON completo como string
                            };

                            await _unidadTrabajo.ordenes.AddAsync(order);
                            await _unidadTrabajo.SaveChangesAsync();
                        }
                        return Ok();
                    }
                    else
                    {
                        return BadRequest("El JSON no contiene un campo 'id'.");
                    }
                }
            }

            catch (Exception ex)
            {
                _fileService.CreateFileInRoot("Error", ex.InnerException is null ? ex.Message : ex.InnerException.Message);
                return BadRequest();
            }
        }

        [HttpPost("receiveTransactions")]
        public async Task<IActionResult> PostTransactions()
        {
            try
            {
                using StreamReader stream = new StreamReader(Request.Body);
                var data = await stream.ReadToEndAsync();
                _fileService.CreateFileInRoot("Transacciotions", data);
                using (JsonDocument doc = JsonDocument.Parse(data))
                {
                    JsonElement root = doc.RootElement;

                    // Valida si el JSON contiene la propiedad "id"
                    if (root.TryGetProperty("order_id", out JsonElement idElement))
                    {
                        _unidadTrabajo.DbContext.ChangeTracker.Clear();
                        string orderId = idElement.GetRawText(); // Usa GetRawText para IDs largos
                        var orden = await _unidadTrabajo.transaccionesOrdenes.WhereAsync(x => x.id_orden == orderId);
                        if (!orden.Any())
                        {
                            var trans = new TransaccionesOrdenes
                            {
                                id_orden = orderId,
                                transaccion_obj = data, // Guarda el JSON completo como string
                            };

                            await _unidadTrabajo.transaccionesOrdenes.AddAsync(trans);
                            await _unidadTrabajo.SaveChangesAsync();
                        }
                        return Ok();
                    }
                    else
                    {
                        return BadRequest("El JSON no contiene un campo 'id'.");
                    }
                }
            }

            catch (Exception ex)
            {
                _fileService.CreateFileInRoot("Error", ex.InnerException is null ? ex.Message : ex.InnerException.Message);
                return BadRequest();
            }
        }

        [HttpPost("receiveInventory")]
        public async Task<IActionResult> PostInventory()
        {
            using StreamReader stream = new StreamReader(Request.Body);
            var data = await stream.ReadToEndAsync();
            using (JsonDocument doc = JsonDocument.Parse(data))
            {
                JsonElement root = doc.RootElement;

                if (root.TryGetProperty("client_details", out JsonElement clientElement))
                {
                    // Extraemos las propiedades del cliente
                    string email = clientElement.GetProperty("email").GetString()!;
                    string phone = clientElement.GetProperty("phone").GetString()!;
                    string firstName = clientElement.GetProperty("first_name").GetString()!;
                    string lastName = clientElement.GetProperty("last_name").GetString()!;
                }

                var order = new Ordenes
                {
                    id_orden = root.GetProperty("id").ToString(),
                    orden_obj = data,
                };
                await _unidadTrabajo.ordenes.AddAsync(order);
                await _unidadTrabajo.SaveChangesAsync();
            }

            return Ok();

        }
    }
}
