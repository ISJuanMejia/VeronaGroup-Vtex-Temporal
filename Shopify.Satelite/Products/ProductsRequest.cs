using Compartido.Apis;
using Compartido.Configuraciones;
using Compartido.Entidades.BaseDatosCliente;
using Compartido.UnidadTrabajo;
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
            await unitOfWork.DeleteTable<Variantes>();
            await unitOfWork.DeleteTable<Productos>();
            bool indicator = true;

            try
            {
                if (ObtenerProductos != null)
                {

                    await api.DataRequest(ObtenerProductos, "");
                    while (indicator)
                    {
                        if (!string.IsNullOrEmpty(api.DataProcess[1]))
                        {
                            await SaveProducts(api.DataProcess[1].ToString(), unitOfWork, indicator);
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
                var interfaceQueries = GetOflineInterfaceConfig(argumento);

                if (!interfaceQueries.Any()) return;

                foreach (var query in interfaceQueries)
                {
                    var dataTable = await _execSqlData.GetQueryDTAsync(query.query, connectionString);

                    if (dataTable.Rows.Count == 0) continue;

                    var inventoryItems = dataTable.AsEnumerable().Select(row => new
                    {
                        id_variante = row.Field<string>("id_variante") ?? string.Empty,
                        bodega = row.Field<string>("bodega") ?? string.Empty,
                        inventario_obj = row.Field<string>("inventario_obj") ?? string.Empty,
                        sku_erp = row.Field<string>("barcode") ?? string.Empty
                    }).ToList();

                    foreach (var item in inventoryItems)
                    {
                        var inventory = await unitOfWork.inventarios.FirstOrDefaultAsync(x => x.id_variante == int.Parse(item.id_variante));

                        if (inventory == null)
                        {
                            var newInventoryItem = new Inventarios
                            {
                                bodega = item.bodega,
                                id_variante = int.Parse(item.id_variante),
                                inventario_obj = item.inventario_obj,
                                sku_erp = item.sku_erp
                            };
                            await unitOfWork.inventarios.AddAsync(newInventoryItem);
                            await unitOfWork.SaveChangesAsync();
                        }
                        else
                        {
                            if (
                                inventory.sku_erp != item.sku_erp || 
                                inventory.bodega != item.bodega || 
                                inventory.inventario_obj != item.inventario_obj
                            )
                            {
                                inventory.sku_erp = item.sku_erp;
                                inventory.bodega = item.bodega;
                                inventory.inventario_obj = item.inventario_obj;
                                inventory.sincronizado = false;
                                inventory.fecha_sincronizacion = null;

                                await unitOfWork.inventarios.UpdateAsync(inventory);
                                await unitOfWork.SaveChangesAsync();
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                AgregarTransaccionLog($"Excepción al crear productos, error: {ex.InnerException?.Message ?? ex.Message}", fechaInicioProceso, false);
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
                var json = await _execSqlData.GetQueryTextAsync(conexion, argumento);
                List<Productos> productsList = new();
                List<string> productsListError = new();
                List<Variantes> variantsList = new();
                using var jsonDocument = JsonDocument.Parse(json);
                var erpProducts = jsonDocument.RootElement.EnumerateArray();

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
                                //var idt = product.GetProperty("title").GetString();
                                var productJson = product.GetRawText();
                                var response = await api.AddProductAsync(productJson);
                                if (response.Item1 == "Ok")
                                {
                                    var jsonObject = JsonNode.Parse(response.Item2);
                                    var productObj = jsonObject?["product"];
                                    var variants = jsonObject?["product"]?["variants"]?.AsArray();
                                    var id = Int64.Parse(productObj?["id"]?.ToString()!);
                                    var jsonProduct = productObj?.ToJsonString();
                                    //string concatenatedSkus = string.Join(", ", variants.Select(variant => variant["sku"].ToString()));

                                    variantsList.AddRange(product.GetProperty("variants").EnumerateArray()
                                         .Select(variant =>
                                         {
                                             return new Variantes
                                             {
                                                 id_variante = variant.GetProperty("id").GetInt64(),
                                                 id_producto = variant.GetProperty("product_id").GetInt64(),
                                                 sku_erp = variant.GetProperty("barcode").GetString() ?? variant.GetProperty("sku").GetString(),
                                                 variante_obj = variant.ToString(),
                                             };
                                         }));
                                    var savedProduct = new Productos
                                    {
                                        id_tienda = 1,
                                        fecha_sincronizacion = DateTime.Now,
                                        //sku = concatenatedSkus,
                                        id_producto = id,
                                        producto_obj = jsonProduct,
                                        sincronizado = true
                                    };
                                    productsList.Add(savedProduct);
                                }
                                else
                                {
                                    var id = product.GetProperty("id").GetString();
                                    productsListError.Add(id);
                                    AgregarTransaccionLog($"Excepción al crear productos, error: {response.Item2}", fechaInicioProceso, false);
                                }
                            }
                            catch (Exception ex)
                            {
                                AgregarTransaccionLog($"Excepción al crear productos, error: {ex.Message}", fechaInicioProceso, false);
                            }
                        }));
                    });

                    await Task.WhenAll(tasks);

                    if (productsList.Any())
                    {
                        await unitOfWork.productos.AddRangeAsync(productsList);

                    }
                    if (variantsList is { })
                    {
                        await unitOfWork.variantes.AddRangeAsync(variantsList);
                    }
                    await unitOfWork.SaveChangesAsync();

                    if (erpProducts.Count() == productsList.Count())
                        AgregarTransaccionLog($"La transaccion termino correctamente.", fechaInicioProceso, true);
                    else
                        AgregarTransaccionLog($"La transaccion termino con errores, id: {string.Join(",", productsListError)}", fechaInicioProceso, false);
                }

            }
            catch (Exception ex)
            {
                AgregarTransaccionLog($"Excepción al crear productos, error: {ex.InnerException?.Message ?? ex.Message}", fechaInicioProceso, false);
            }
        }
        public async Task SaveProducts(string Products, UnitOfWork uw, bool respuesta = false)
        {
            try
            {
                if (respuesta)
                {
                    List<Variantes> variantsList = new();
                    using (JsonDocument doc = JsonDocument.Parse(Products))
                    {
                        var productsArray = doc.RootElement.GetProperty("products").EnumerateArray();

                        var productos = productsArray.Select(product =>
                         {
                             try
                             {

                                 variantsList.AddRange(product.GetProperty("variants").EnumerateArray()
                                 .Select(variant =>
                                 {
                                     return new Variantes
                                     {
                                         id_variante = variant.GetProperty("id").GetInt64(),
                                         id_producto = variant.GetProperty("product_id").GetInt64(),
                                         sku_erp = variant.GetProperty("barcode").GetString() ?? variant.GetProperty("sku").GetString(),
                                         variante_obj = variant.ToString(),
                                     };
                                 }));

                                 return new Productos
                                 {
                                     id_producto = product.GetProperty("id").GetInt64(),
                                     id_tienda = 1,
                                     fecha_sincronizacion = DateTime.Now,
                                     producto_obj = product.ToString(),
                                     sincronizado = false
                                 };
                             }
                             catch (Exception ex)
                             {
                                 AgregarTransaccionLog($"Error al descargar productos: {ex.InnerException?.Message ?? ex.Message}", fechaInicioProceso, false);
                                 return null;
                             }
                         }).Where(p => p != null).ToList();
                        if (productos is { })
                        {
                            await uw.productos.AddRangeAsync(productos!);
                        }

                        if (variantsList is { })
                        {
                            await uw.variantes.AddRangeAsync(variantsList);
                        }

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

    }
}
