using Compartido.Apis;
using Compartido.Configuraciones;
using Compartido.Entidades.BaseDatosCliente;
using Compartido.UnidadTrabajo;
using Microsoft.IdentityModel.Tokens;
using Newtonsoft.Json.Linq;
using Shopify.Satelite.SqlData;
using System.Data;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace Shopify.Satelite.Products
{
    public class Products : Interfaces
    {
        ShopifyApiClient api = new();
        public async Task ProductRequest(UnitOfWork unitOfWork)
        {
            bool indicator = true;
            var existingProducts = await unitOfWork.productos.GetAllAsync();
            var existingVariants = await unitOfWork.variantes.GetAllAsync();

            try
            {
                if (ObtenerProductos != null)
                {

                    await api.DataRequest(ObtenerProductos, "");
                    while (indicator)
                    {
                        if (!string.IsNullOrEmpty(api.DataProcess[1]))
                        {
                            await SaveProducts(api.DataProcess[1].ToString(), unitOfWork, existingProducts, existingVariants, indicator);
                        }

                        if (!string.IsNullOrEmpty(api.DataProcess[0]))
                        {
                            var response = await api.DataRequestURLAsync(api.DataProcess[0]);
                            api.DataProcess[0] = response[0];
                            api.DataProcess[1] = response[1];
                        }
                        else
                        {
                            indicator = false;
                        }

                    }
                    await InventoryRequest(unitOfWork);
                    AgregarTransaccionLog("Descarga exitosa", fechaInicioProceso, true);
                }
            }
            catch (Exception ex)
            {
                AgregarTransaccionLog($"Error al descargar productos: {ex.InnerException?.Message ?? ex.Message}", fechaInicioProceso, false);
                //Error.Append(ex.Message);
            }
        }

        public async Task InventoryRequest(UnitOfWork unitOfWork)
        {
            try
            {
                bool indicator = true;
                var response = await api.GetShopifyAsync("locations.json");
                var content = await response.Content.ReadAsStringAsync();
                if (response.IsSuccessStatusCode)
                {
                    JObject jsonObject = JObject.Parse(content);
                    List<InventarioBodegaEcommerce> inventario = new();

                    foreach (var location in jsonObject["locations"])
                    {
                        indicator = true;
                        await api.DataRequest($"locations/{location["id"].Value<long>()}/inventory_levels.json?limit=250", "");

                        while (indicator)
                        {
                            if (!string.IsNullOrEmpty(api.DataProcess[1]))
                            {
                                JObject jsonObject3 = JObject.Parse(api.DataProcess[1].ToString());

                                inventario.AddRange(jsonObject3["inventory_levels"]!
                                    .Select(variant =>
                                    {
                                        return new InventarioBodegaEcommerce
                                        {
                                            locacion = variant["location_id"]!.Value<long>(),
                                            inventory_item_id = variant["inventory_item_id"]!.Value<long>(),
                                            descripcion = location["name"]!.Value<string>()
                                        };
                                    }));

                            }

                            if (!string.IsNullOrEmpty(api.DataProcess[0]))
                            {
                                var response2 = await api.DataRequestURLAsync(api.DataProcess[0]);
                                api.DataProcess[0] = response2[0];
                                api.DataProcess[1] = response2[1];
                            }
                            else
                            {
                                indicator = false;
                            }

                        }
                    }
                    await unitOfWork.inventarioBodegaEcommerce.AddRangeAsync(inventario);
                    await unitOfWork.SaveChangesAsync();
                }
            }
            catch (Exception ex)
            {

                throw;
            }
        }

        public async Task InventoryDownload(UnitOfWork unitOfWork, ExecSqlData _execSqlData, int argumento)
        {
            try
            {
                var connectionString = unitOfWork.GetConnectionString();
                var query = GetOflineInterfaceConfig(argumento).FirstOrDefault()?.query;

                if (string.IsNullOrEmpty(query)) return;

                // Obtén los datos de la consulta
                var dataTable = await _execSqlData.GetQueryDTAsync(query, connectionString);

                if (dataTable.Rows.Count == 0) return;

                // Convierte los datos de la consulta a una lista de objetos
                var inventoryItems = dataTable.AsEnumerable().Select(row => new
                {
                    f400_cant_existencia_1 = row.Field<int>("f400_cant_existencia_1"),
                    f400_cant_comprometida_1 = row.Field<int>("f400_cant_comprometida_1"),
                    f400_cant_pos_1 = row.Field<int>("f400_cant_pos_1"),
                    f121_id_barras_principal = row.Field<string>("f121_id_barras_principal") ?? string.Empty,
                    f150_id = row.Field<string>("f150_id") ?? string.Empty,
                    id_location = row.Field<string>("id_location") ?? string.Empty
                }).ToList();

                var newInventories = new List<Inventarios>();
                var updatedInventories = new List<Inventarios>();

                var variantes = await unitOfWork.variantes.GetAllAsync();
                var inventarios = await unitOfWork.inventarios.GetAllAsync();

                foreach (var item in inventoryItems)
                {
                    try
                    {
                        // Busca la variante correspondiente al SKU
                        var currentVariants = variantes.Where(v => v.sku_erp == item.f121_id_barras_principal);

                        foreach (var v in currentVariants)
                        {
                            if (v != null && !v.variante_obj.IsNullOrEmpty())
                            {
                                // Extrae el inventory_item_id del JSON variantes_obj
                                var inventoryItemId = JsonDocument.Parse(v.variante_obj)
                                    .RootElement.GetProperty("inventory_item_id").GetInt64();

                                // Calcula el valor de available
                                var available = item.f400_cant_existencia_1 - item.f400_cant_comprometida_1 - item.f400_cant_pos_1;

                                // Genera el JSON para inventario_obj
                                var inventarioObj = new
                                {
                                    location_id = item.id_location,
                                    inventory_item_id = inventoryItemId.ToString(),
                                    available = available
                                };
                                var inventarioObjJson = JsonSerializer.Serialize(inventarioObj);

                                // Busca el inventario existente
                                var currentInventory = inventarios
                                    .FirstOrDefault(x => x.id_variante == v.id_variante.ToString() && x.bodega == item.f150_id);

                                if (currentInventory == null)
                                {
                                    // Si no existe, crea un nuevo inventario
                                    newInventories.Add(new Inventarios
                                    {
                                        bodega = item.f150_id,
                                        id_variante = v.id_variante.ToString(),
                                        inventario_obj = inventarioObjJson,
                                        sku_erp = item.f121_id_barras_principal
                                    });
                                }
                                else if (
                                    currentInventory.sku_erp != item.f121_id_barras_principal ||
                                    currentInventory.bodega != item.f150_id ||
                                    currentInventory.inventario_obj != inventarioObjJson)
                                {
                                    // Si existe y hay cambios, actualiza el inventario
                                    currentInventory.sku_erp = item.f121_id_barras_principal;
                                    currentInventory.bodega = item.f150_id;
                                    currentInventory.inventario_obj = inventarioObjJson;
                                    currentInventory.sincronizado = false;
                                    currentInventory.fecha_sincronizacion = null;

                                    updatedInventories.Add(currentInventory);
                                }
                            }
                        }
                    }
                    catch (Exception ex)
                    {
                        AgregarTransaccionLog($"Error procesando item SKU: {item.f121_id_barras_principal} - {ex.Message}", fechaInicioProceso, false);
                    }
                }

                // Inserta y actualiza en lote
                if (newInventories.Any())
                {
                    await unitOfWork.inventarios.AddRangeAsync(newInventories);
                    AgregarTransaccionLog($"Inventario descargado para {newInventories.Count} productos nuevos.", DateTime.Now, true);
                }

                if (updatedInventories.Any())
                {
                    await unitOfWork.inventarios.UpdateRangeAsync(updatedInventories);
                    AgregarTransaccionLog($"Inventario actualizado para {updatedInventories.Count} productos existentes.", DateTime.Now, true);
                }

                await unitOfWork.SaveChangesAsync();
            }
            catch (Exception ex)
            {
                AgregarTransaccionLog($"Excepción al descargar inventario, error: {ex.InnerException?.Message ?? ex.Message}", fechaInicioProceso, false);
            }
        }

        public async Task InventoryUpdate(UnitOfWork _unitOfWork)
        {
            var inventarioList = new List<Inventarios>();
            var inventario = await _unitOfWork.inventarios.WhereAsync(x => !x.sincronizado);

            foreach (var data in inventario)
            {
                try
                {
                    var response = await api.PostShopifyAsync("inventory_levels/set.json", data?.inventario_obj!);
                    if (response.IsSuccessStatusCode && data != null)
                    {
                        inventarioList.Add(data);
                    }
                    await Task.Delay(250);
                }
                catch (Exception ex)
                {
                    AgregarTransaccionLog($"Excepción al procesar el inventario, error: {ex.Message}", fechaInicioProceso, false);
                }
            }

            if (inventarioList.Any())
            {
                inventarioList.ForEach(x =>
                {
                    x.sincronizado = true;
                    x.fecha_sincronizacion = DateTime.Now.ToLocalTime();
                });

                await _unitOfWork.inventarios.UpdateRangeAsync(inventarioList);
                await _unitOfWork.SaveChangesAsync();

                AgregarTransaccionLog($"Inventario actualizado para {inventarioList.Count} productos.", DateTime.Now, true);
            }
        }

        // !Shopify limita la cantidad de peticiones simultaneas
        public async Task ParallelInventoryUpdate(UnitOfWork _unitOfWork)
        {
            List<Inventarios> inventarioList = new();
            var inventario = await _unitOfWork.inventarios.WhereAsync(x => !x.sincronizado);

            var tasks = new List<Task>();
            var options = new ParallelOptions
            {
                MaxDegreeOfParallelism = 1
            };
            Parallel.ForEach(inventario, options, data =>
            {
                tasks.Add(Task.Run(async () =>
                {
                    try
                    {
                        var response = await api.PostShopifyAsync("inventory_levels/set.json", data?.inventario_obj!);
                        if (response.IsSuccessStatusCode && data != null)
                        {
                            inventarioList.Add(data);
                        }
                    }
                    catch (Exception ex)
                    {
                        AgregarTransaccionLog($"Excepción al procesar el inventario, error: {ex.Message}", fechaInicioProceso, false);
                    }
                }));
            });

            await Task.WhenAll(tasks);

            if (inventarioList.Any())
            {
                inventarioList.ForEach(x =>
                {
                    x.sincronizado = true;
                    x.fecha_sincronizacion = DateTime.Now.ToLocalTime();
                });

                await _unitOfWork.inventarios.UpdateRangeAsync(inventarioList);
                await _unitOfWork.SaveChangesAsync();
            }
        }

        public async Task PriceUpdate(UnitOfWork _unitOfWork)
        {
            var preciosList = new List<Precios>();
            var precios = await _unitOfWork.precios.WhereAsync(x => !x.sincronizado);

            foreach (var data in precios)
            {
                try
                {
                    var response = await api.PutShopifyAsync($"variants/{data.id_variante}.json", data?.precio_obj!);
                    if (response.IsSuccessStatusCode && data != null)
                    {
                        preciosList.Add(data);
                    }
                    await Task.Delay(250);
                }
                catch (Exception ex)
                {
                    AgregarTransaccionLog($"Excepción al actualizar el precio, error: {ex.Message}", fechaInicioProceso, false);
                }
            }

            if (preciosList.Any())
            {
                preciosList.ForEach(x =>
                {
                    x.sincronizado = true;
                    x.fecha_sincronizacion = DateTime.Now.ToLocalTime();
                });

                await _unitOfWork.precios.UpdateRangeAsync(preciosList);
                await _unitOfWork.SaveChangesAsync();
            }
        }

        public async Task ParallelPriceUpdate(UnitOfWork _unitOfWork)
        {
            List<Precios> preciosList = new();
            var inventario = await _unitOfWork.precios.WhereAsync(x => !x.sincronizado);

            var tasks = new List<Task>();
            var options = new ParallelOptions
            {
                MaxDegreeOfParallelism = 10
            };
            Parallel.ForEach(inventario, options, data =>
            {
                tasks.Add(Task.Run(async () =>
                {
                    try
                    {
                        var response = await api.PutShopifyAsync($"variants/{data.id_variante}.json", data?.precio_obj!);
                        if (response.IsSuccessStatusCode)
                        {
                            preciosList.Add(data);
                        }
                    }
                    catch (Exception ex)
                    {
                        AgregarTransaccionLog($"Excepción al procesar precio, error: {ex.Message}", fechaInicioProceso, false);
                    }
                }));
            });

            await Task.WhenAll(tasks);

            if (preciosList.Any())
            {
                preciosList.ForEach(x =>
                {
                    x.sincronizado = true;
                    x.fecha_sincronizacion = DateTime.Now.ToLocalTime();
                });

                await _unitOfWork.precios.UpdateRangeAsync(preciosList);
                await _unitOfWork.SaveChangesAsync();
            }
        }
        public async Task ProductAdd(UnitOfWork unitOfWork, ExecSqlData _execSqlData, int argumento)
        {
            try
            {
                var conexion = unitOfWork.GetConnectionString();
                var erpProducts = await _execSqlData.GetQueryTextAsync(conexion, argumento);
                List<string> productsCreated = new();
                List<string> productsNotCreated = new();

                if (erpProducts.Any())
                {
                    var tasks = new List<Task>();
                    var options = new ParallelOptions
                    {
                        MaxDegreeOfParallelism = 10
                    };

                    Parallel.ForEach(erpProducts, options, product =>
                    {
                        tasks.Add(Task.Run(async () =>
                        {
                            try
                            {
                                // Llama a la API para crear el producto en Shopify
                                var response = await api.AddProductAsync(product);

                                if (response.Item1 == "Ok")
                                {
                                    // Si el producto se creó correctamente, registra en la lista de productos creados
                                    productsCreated.Add(product.ToString());
                                    AgregarTransaccionLog($"Producto creado correctamente: {product}", fechaInicioProceso, true);
                                }
                                else
                                {
                                    // Si hubo un error, registra en la lista de productos no creados
                                    productsNotCreated.Add(product.ToString());
                                    AgregarTransaccionLog($"Error al crear producto: {response.Item2}", fechaInicioProceso, false);
                                }
                            }
                            catch (Exception ex)
                            {
                                // Registra el producto en la lista de productos no creados en caso de excepción
                                productsNotCreated.Add(product.ToString());
                                AgregarTransaccionLog($"Excepción al crear producto: {ex.Message}", fechaInicioProceso, false);
                            }
                        }));
                    });

                    await Task.WhenAll(tasks);

                    // Registra un resumen de la operación
                    if (productsCreated.Count > 0)
                    {
                        AgregarTransaccionLog($"Productos creados: {string.Join(", ", productsCreated)}", fechaInicioProceso, true);
                    }
                    if (productsNotCreated.Count > 0)
                    {
                        AgregarTransaccionLog($"Productos no creados: {string.Join(", ", productsNotCreated)}", fechaInicioProceso, false);
                    }

                    // Llama al método ProductRequest para guardar o actualizar los productos en la base de datos
                    await ProductRequest(unitOfWork);
                }
            }
            catch (Exception ex)
            {
                AgregarTransaccionLog($"Excepción al procesar productos: {ex.InnerException?.Message ?? ex.Message}", fechaInicioProceso, false);
            }
        }
        public async Task SaveProducts(string Products, UnitOfWork uw, IEnumerable<Productos> existingProducts, IEnumerable<Variantes> existingVariants, bool respuesta = false)
        {
            try
            {
                var productsToAdd = new List<Productos>();
                var productsToEdit = new List<Productos>();
                var variantsToAdd = new List<Variantes>();
                var variantsToEdit = new List<Variantes>();

                if (respuesta)
                {
                    using (JsonDocument doc = JsonDocument.Parse(Products))
                    {
                        var productsArray = doc.RootElement.GetProperty("products").EnumerateArray();

                        foreach (var product in productsArray)
                        {
                            var productId = product.GetProperty("id").GetInt64();
                            var productObj = product.ToString();

                            foreach (var variant in product.GetProperty("variants").EnumerateArray())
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

                                var existingVariant = existingVariants.FirstOrDefault(x => x.id_variante == v.id_variante);
                                if (existingVariant == null)
                                {
                                    variantsToAdd.Add(v);
                                }
                                else if (existingVariant.sku_erp != v.sku_erp || existingVariant.variante_obj != v.variante_obj)
                                {
                                    v.id = existingVariant.id;
                                    variantsToEdit.Add(v);
                                }
                            }

                            var p = new Productos
                            {
                                id_producto = productId,
                                id_tienda = 1,
                                fecha_sincronizacion = DateTime.Now,
                                producto_obj = productObj,
                                sincronizado = true
                            };

                            var existingProduct = existingProducts.FirstOrDefault(x => x.id_producto == p.id_producto);
                            if (existingProduct == null)
                            {
                                productsToAdd.Add(p);
                            }
                            else if (p.producto_obj != existingProduct.producto_obj)
                            {
                                p.id = existingProduct.id;
                                productsToEdit.Add(p);
                            }
                        }

                        if (productsToAdd.Any())
                            await uw.productos.AddRangeAsync(productsToAdd);

                        if (productsToEdit.Any())
                            await uw.productos.UpdateRangeAsync(productsToEdit);

                        if (variantsToAdd.Any())
                            await uw.variantes.AddRangeAsync(variantsToAdd);

                        if (variantsToEdit.Any())
                            await uw.variantes.UpdateRangeAsync(variantsToEdit);

                        await uw.SaveChangesAsync();
                    }
                }
            }
            catch (System.Text.Json.JsonException ex)
            {
                Console.WriteLine($"Error al analizar el JSON: {ex.Message}");
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error general: {ex.Message}");
            }
        }

        public async Task ResetAttempts(UnitOfWork uw)
        {
            try
            {
                var fechaLimite = DateTime.Now.AddDays(-5);
                var orders = await uw.ordenes.WhereAsync(x => x.id_estado != 5 && x.intentos > 3 && x.fecha_creacion >= fechaLimite);

                if (orders.Any())
                {
                    foreach (var order in orders)
                    {
                        order.intentos = 0;
                    }

                    await uw.ordenes.UpdateRangeAsync(orders);
                    await uw.SaveChangesAsync();
                }
            }
            catch (Exception ex)
            {
                while (ex.InnerException != null)
                {
                    ex = ex.InnerException;
                }
                Console.WriteLine($"Error al reiniciar el número de intentos: {ex.Message}");
            }
        }
    }
}
