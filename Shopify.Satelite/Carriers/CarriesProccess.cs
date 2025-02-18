using Compartido.Configuraciones;
using Compartido.Entidades.BaseDatosCliente;
using Compartido.UnidadTrabajo;
using Shopify.Satelite.Apis;
using Shopify.Satelite.SqlData;
using System.Collections.Concurrent;
using System.Data;
using System.Xml.Linq;

namespace Shopify.Satelite.Carriers
{
    public class CarriesProccess : Interfaces
    {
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
    }
}
