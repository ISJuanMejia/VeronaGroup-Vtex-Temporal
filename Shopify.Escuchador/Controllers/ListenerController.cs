using Compartido.Entidades.BaseDatosCliente;
using Compartido.UnidadTrabajo;
using Microsoft.AspNetCore.Mvc;
using Shopify.Escuchador.Services;
using System.Text.Json;
namespace DidiFood.Escuchador.Controllers
{
    /// <summary>
    /// Controlador para recibir y procesar diferentes tipos de datos provenientes de Shopify.
    /// </summary>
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

        /// <summary>
        /// Recibe y procesa órdenes enviadas desde Shopify.
        /// Guarda el JSON recibido en un archivo y almacena la orden en la base de datos si no existe.
        /// </summary>
        /// <returns>Respuesta HTTP indicando el resultado de la operación.</returns>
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
                        var orden = await _unidadTrabajo.ordenes.WhereAsync(x => x.id_orden == orderId);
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

        /// <summary>
        /// Recibe y procesa transacciones asociadas a órdenes desde Shopify.
        /// Guarda el JSON recibido en un archivo y almacena la transacción en la base de datos.
        /// </summary>
        /// <returns>Respuesta HTTP indicando el resultado de la operación.</returns>
        [HttpPost("receiveTransactions")]
        public async Task<IActionResult> PostTransactions()
        {
            try
            {
                using StreamReader stream = new StreamReader(Request.Body);
                var data = await stream.ReadToEndAsync();
                _fileService.CreateFileInRoot("Transactions", data);
                using (JsonDocument doc = JsonDocument.Parse(data))
                {
                    JsonElement root = doc.RootElement;

                    // Valida si el JSON contiene la propiedad "id"
                    if (root.TryGetProperty("order_id", out JsonElement idElement))
                    {
                        _unidadTrabajo.DbContext.ChangeTracker.Clear();
                        string orderId = idElement.GetRawText(); // Usa GetRawText para IDs largos
                        var trans = new TransaccionesOrdenes
                        {
                            id_orden = orderId,
                            transaccion_obj = data, // Guarda el JSON completo como string
                        };
                        await _unidadTrabajo.transaccionesOrdenes.AddAsync(trans);
                        await _unidadTrabajo.SaveChangesAsync();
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

        /// <summary>
        /// Recibe y procesa información de inventario desde Shopify.
        /// Extrae detalles del cliente y almacena la orden en la base de datos.
        /// </summary>
        /// <returns>Respuesta HTTP indicando el resultado de la operación.</returns>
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

        /// <summary>
        /// Recibe y procesa productos desde Shopify.
        /// Guarda el JSON recibido en un archivo y actualiza o crea productos y variantes en la base de datos.
        /// </summary>
        /// <returns>Respuesta HTTP indicando el resultado de la operación.</returns>
        [HttpPost("receiveProducts")]
        public async Task<IActionResult> PostProducts()
        {
            using StreamReader stream = new StreamReader(Request.Body);
            var data = await stream.ReadToEndAsync();
            _fileService.CreateFileInRoot("products", data);
            using (JsonDocument doc = JsonDocument.Parse(data))
            {
                JsonElement root = doc.RootElement;

                // Valida si el JSON contiene la propiedad "id"
                if (root.TryGetProperty("id", out JsonElement idElement))
                {
                    _unidadTrabajo.DbContext.ChangeTracker.Clear();
                    string productId = idElement.GetRawText().Replace("\"", "");
                    if (long.TryParse(productId, out long productIdLong))
                    {
                        var product = await _unidadTrabajo.productos.FirstOrDefaultAsync(x => x.id_producto == productIdLong);

                        if (product != null)
                        {
                            // Si existe, actualiza el producto
                            product.producto_obj = data;
                            await _unidadTrabajo.productos.UpdateAsync(product);

                            foreach (var variant in root.GetProperty("variants").EnumerateArray())
                            {
                                var v = new Variantes
                                {
                                    id_variante = variant.GetProperty("id").GetInt64(),
                                    id_producto = variant.GetProperty("product_id").GetInt64(),
                                    sku_erp = variant.GetProperty("barcode").GetString() ?? variant.GetProperty("sku").GetString(),
                                    variante_obj = variant.ToString(),
                                    sincronizado = true,
                                    fecha_sincronizacion = DateTime.Now
                                };

                                var existingVariant = await _unidadTrabajo.variantes.FirstOrDefaultAsync(x => x.id_variante == v.id_variante);
                                if (existingVariant == null)
                                {
                                    await _unidadTrabajo.variantes.AddAsync(v);
                                }
                                else if (existingVariant.sku_erp != v.sku_erp || existingVariant.variante_obj != v.variante_obj)
                                {
                                    v.id = existingVariant.id;
                                    await _unidadTrabajo.variantes.UpdateAsync(v);
                                }
                            }
                        }
                        else
                        {
                            // Si no existe, lo crea
                            var newProduct = new Productos
                            {
                                id_producto = productIdLong,
                                id_tienda = 1,
                                fecha_sincronizacion = DateTime.Now,
                                producto_obj = data,
                                sincronizado = true
                            };
                            await _unidadTrabajo.productos.AddAsync(newProduct);

                            foreach (var variant in root.GetProperty("variants").EnumerateArray())
                            {
                                var v = new Variantes
                                {
                                    id_variante = variant.GetProperty("id").GetInt64(),
                                    id_producto = variant.GetProperty("product_id").GetInt64(),
                                    sku_erp = variant.GetProperty("barcode").GetString() ?? variant.GetProperty("sku").GetString(),
                                    variante_obj = variant.ToString(),
                                    sincronizado = true,
                                    fecha_sincronizacion = DateTime.Now
                                };

                                var existingVariant = await _unidadTrabajo.variantes.FirstOrDefaultAsync(x => x.id_variante == v.id_variante);
                                if (existingVariant == null)
                                {
                                    await _unidadTrabajo.variantes.AddAsync(v);
                                }
                            }
                        }
                        await _unidadTrabajo.SaveChangesAsync();
                    }
                    else
                    {
                        return BadRequest("El campo 'id' no es un número válido.");
                    }
                }
                else
                {
                    return BadRequest("El JSON no contiene un campo 'id'.");
                }
            }

            return Ok();
        }
    }
}
