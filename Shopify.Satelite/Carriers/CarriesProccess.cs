using Compartido.Apis;
using Compartido.Configuraciones;
using Compartido.Entidades.BaseDatosCliente;
using Compartido.UnidadTrabajo;
using Shopify.Satelite.Apis;
using Shopify.Satelite.SqlData;
using System.Collections.Concurrent;
using System.Data;
using System.Text.Json;
using System.Xml.Linq;

namespace Shopify.Satelite.Carriers
{
    public class CarriesProccess : Interfaces
    {
        ShopifyApiClient api = new();
        private readonly ConcurrentBag<string> successfulOrders = new();
        private readonly ConcurrentBag<string> failedOrders = new();
        private readonly List<GuiasTransportadoras> guiasList = new();
        public async Task CoordinadoraShippingProccess(UnitOfWork _unitOfWork, ExecSqlData _execSqlData, int idInterface)
        {
            successfulOrders.Clear();
            failedOrders.Clear();
            try
            {
                var conexion = _unitOfWork.GetConnectionString();
                var interfaceQueries = GetOflineInterfaceConfig(idInterface);
                if (!interfaceQueries.Any())
                    AgregarTransaccionLog($"No se encotraron queries para la interface {idInterface}", fechaInicioProceso, false);

                var dataTable = await _execSqlData.GetQueryDTAsync(interfaceQueries.FirstOrDefault()?.query!, conexion);

                if (dataTable.Rows.Count == 0) return;

                var orders = dataTable.AsEnumerable().Select(row => new ProccessData
                {
                    Id = row.Field<string>("id_orden") ?? string.Empty,
                    Data = row.Field<string>("xml") ?? string.Empty,
                }).ToList();

                foreach (var order in orders)
                {

                    string noGuia = string.Empty;
                    try
                    {
                        var responses = await CarriesApiClient.CoordinadoraSoapPost(order.Data, CoordinadoraUrlBase!);
                        if (responses.StatusCode != System.Net.HttpStatusCode.OK)
                        {
                            failedOrders.Add(order.Id);
                            AgregarTransaccionLog($"Error al generar guia, order_id: {order.Id}, Error: {await responses.Content.ReadAsStringAsync()}", fechaInicioProceso, false);
                            continue;
                        }
                        if (responses.StatusCode == System.Net.HttpStatusCode.OK)
                        {
                            successfulOrders.Add(order.Id);
                            var xmlResponse = await responses.Content.ReadAsStringAsync();
                            var doc = XDocument.Parse(xmlResponse);
                            noGuia = doc.Descendants("codigo_remision").FirstOrDefault()?.Value!;
                            var guias = new GuiasTransportadoras
                            {
                                guia = noGuia,
                                id_orden = order.Id,
                                fecha_creacion = DateTime.Now.ToUniversalTime(),
                                id_transportadora = 1,
                                guia_obj = xmlResponse
                            };
                            guiasList.Add(guias);

                            // Cambiar el estado de fulfillment en Shopify
                            await UpdateShopifyFulfillmentStatus(_unitOfWork, guias);

                            AgregarTransaccionLog($"Guía generada exitosamente para la orden {order.Id}, número de guía: {noGuia}", DateTime.Now, true);
                        }
                        await registerOrderResult(order, responses);
                    }

                    catch (Exception ex)
                    {
                        AgregarTransaccionLog($"Error al guardar orden#{order.Id}, guia#{noGuia}, Error: {ex.InnerException?.Message ?? ex.Message}", fechaInicioProceso, false);
                        throw;
                    }

                }
                await UpdateOrderStatuses(_unitOfWork, successfulOrders, o => { o.id_estado++; o.intentos = 0; });
                await UpdateOrderStatuses(_unitOfWork, failedOrders, o => o.intentos++);
                await _unitOfWork.guiasTransportadoras.AddRangeAsync(guiasList);
                await _unitOfWork.SaveChangesAsync();

            }
            catch (Exception ex)
            {
                throw;
            }
        }
        private async Task registerOrderResult(ProccessData order, HttpResponseMessage response)
        {
            var orderId = order.Id.Replace("\"", "");
            if (response.IsSuccessStatusCode)
            {
                successfulOrders.Add(orderId);
                AgregarTransaccionLog($"Order {orderId} imported successfully!", DateTime.Now, true);
            }
            else
            {
                failedOrders.Add(orderId);
                AgregarTransaccionLog($"Error importing order {orderId}: {await response.Content.ReadAsStringAsync()}", DateTime.Now, false);
            }
        }

        private async Task UpdateOrderStatuses(UnitOfWork unitOfWork, IEnumerable<string> orderIds, Action<Ordenes> updateAction)
        {

            if (!orderIds.Any()) return;

            unitOfWork.DbContext.ChangeTracker.Clear();
            var orders = await unitOfWork.ordenes.WhereAsync(o => orderIds.Contains(o.id_orden!.Replace("\"", "")));
            orders.ToList().ForEach(updateAction);

            await unitOfWork.ordenes.UpdateRangeAsync(orders);
            await unitOfWork.SaveChangesAsync();
        }

        private async Task UpdateShopifyFulfillmentStatus(UnitOfWork unitOfWork, GuiasTransportadoras guias)
        {
            var shopifyOrderId = string.Empty;
            try
            {
                // Obtener la orden de Shopify usando el id_orden
                var order = await unitOfWork.ordenes.FirstOrDefaultAsync(x => x.id_orden == guias.id_orden);
                if (order != null && order.orden_obj != null)
                {
                    using (JsonDocument doc = JsonDocument.Parse(order.orden_obj))
                    {
                        shopifyOrderId = doc.RootElement.GetProperty("id").GetInt64().ToString();
                        if (shopifyOrderId != null)
                        {
                            var fulfillmentOrderResponse = await api.GetShopifyAsync($"orders/{shopifyOrderId}/fulfillment_orders.json");
                            fulfillmentOrderResponse.EnsureSuccessStatusCode();
                            var fulfillmentOrderResult = await fulfillmentOrderResponse.Content.ReadAsStringAsync();
                            var fulfillmentOrderId = string.Empty;

                            using (JsonDocument fulfillmentDoc = JsonDocument.Parse(fulfillmentOrderResult))
                            {
                                JsonElement root = fulfillmentDoc.RootElement;
                                if (root.TryGetProperty("fulfillment_orders", out JsonElement fulfillmentOrders) &&
                                    fulfillmentOrders.ValueKind == JsonValueKind.Array &&
                                    fulfillmentOrders.GetArrayLength() > 0)
                                {
                                    JsonElement firstOrder = fulfillmentOrders[0];
                                    if (firstOrder.TryGetProperty("id", out JsonElement idElement) &&
                                        idElement.ValueKind == JsonValueKind.Number)
                                    {
                                        fulfillmentOrderId = idElement.GetInt64().ToString();
                                    }
                                    else
                                    {
                                        throw new Exception("No se encontró la propiedad 'id' en el primer fulfillment order.");
                                    }
                                }
                                else
                                {
                                    throw new Exception("El array 'fulfillment_orders' está vacío o no existe.");
                                }

                                var fulfillmentData = new
                                {
                                    fulfillment = new
                                    {
                                        message = "Pedido enviado",
                                        notify_customer = true,
                                        tracking_info = new
                                        {
                                            number = guias.guia,
                                            company = "Coordinadora"
                                        },
                                        line_items_by_fulfillment_order = new[]
                                        {
                                            new
                                                {
                                                    fulfillment_order_id = fulfillmentOrderId
                                                }
                                        }
                                    }
                                };

                                var fulfillmentJson = JsonSerializer.Serialize(fulfillmentData);
                                var response = await api.PostShopifyAsync("fulfillments.json", fulfillmentJson);

                                if (!response.IsSuccessStatusCode)
                                {
                                    var error = await response.Content.ReadAsStringAsync();
                                    AgregarTransaccionLog($"Error actualizando fulfillment en Shopify para la orden {shopifyOrderId}: {error}", DateTime.Now, false);
                                }
                                else
                                {
                                    AgregarTransaccionLog($"Fulfillment actualizado en Shopify para la orden {shopifyOrderId}", DateTime.Now, true);
                                }
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                AgregarTransaccionLog($"Excepción al actualizar fulfillment en Shopify para la orden {shopifyOrderId}: {ex.Message}", DateTime.Now, false);
            }
        }
    }
}
