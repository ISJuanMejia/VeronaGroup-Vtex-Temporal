using Compartido.Configuraciones;
using Compartido.Entidades.BaseDatosCliente;
using Compartido.UnidadTrabajo;
using Shopify.Satelite.Apis;
using Shopify.Satelite.SqlData;
using System.Collections.Concurrent;
using System.Data;
using System.Threading.Channels;

namespace Shopify.Satelite.ERP
{
    public class SendERP : Interfaces
    {
        private readonly ConcurrentBag<string> successfulOrders = new();
        private readonly ConcurrentBag<string> failedOrders = new();
        List<string> successfulOrdersList = new List<string>();
        List<string> failedOrdersList = new List<string>();

        public async Task syncErp(UnitOfWork unitOfWork, ExecSqlData execSqlData, int interfaceId)
        {
            var connectionString = unitOfWork.GetConnectionString();
            var interfaceQueries = GetOflineInterfaceConfig(interfaceId);

            if (!interfaceQueries.Any()) return;

            foreach (var query in interfaceQueries)
            {
                successfulOrders.Clear();
                failedOrders.Clear();

                var dataTable = await execSqlData.GetQueryDTAsync(query.query, connectionString);

                if (dataTable.Rows.Count == 0) continue;

                var firstRow = dataTable.Rows[0];

                if (firstRow.Table.Columns.Contains("indicaError"))
                {
                    string errorMensaje = string.Join(" ", firstRow.Table.AsEnumerable().Select(row => row["descripcionError"].ToString()));
                    LogTransaction($"Ocurrio un error al ejecutar el query: {errorMensaje}", DateTime.Now, false);
                    continue;
                }

                if (!firstRow.Table.Columns.Contains("descripcion"))
                {
                    LogTransaction("Parametro invalido: 'descripcion' es obligatorio y debe ser string .", DateTime.Now, false);
                    continue;
                }

                if (!firstRow.Table.Columns.Contains("indicaParalelismo"))
                {
                    LogTransaction($"Parametro invalido: 'indicaParalelismo' es obligatorio y debe ser boleano . Proceso: {firstRow["descripcion"]} ", DateTime.Now, false);
                    continue;
                }

                if (!firstRow.Table.Columns.Contains("idDocumento"))
                {
                    LogTransaction($"Parametro invalido: 'idDocumento' es obligatorio y debe ser entero . Proceso: {firstRow["descripcion"]}", DateTime.Now, false);
                    continue;
                }


                if (!bool.TryParse(firstRow["indicaParalelismo"].ToString(), out var isParallel))
                {
                    LogTransaction("Parametro invalido: 'indicaParalelismo' is required and must be boolean.", DateTime.Now, false);
                    continue;
                }

                var orders = dataTable.AsEnumerable().Select(row => new ProccessData
                {
                    Id = row.Field<string>("idOrden") ?? string.Empty,
                    Data = row.Field<string>("json") ?? string.Empty,
                }).ToList();
                if (isParallel)
                {
                    await proccessDocumentsInParallel(unitOfWork, orders, firstRow);
                }
                else
                {
                    await processDocumentsSequentially(unitOfWork, orders, firstRow);
                }
            }
        }

        private async Task processDocumentsSequentially(UnitOfWork unitOfWork, List<ProccessData> orders, DataRow firstRow)
        {
            foreach (var order in orders)
            {
                var response = await sendRequestToConnekta(firstRow, order.Data);
                var responseBody = await response.Content.ReadAsStringAsync();
                Console.WriteLine(responseBody);
                registerOrderResult(firstRow, order, response, responseBody);
            }

            await UpdateOrderStatuses(unitOfWork, successfulOrders, o => { o.id_estado++; o.intentos = 0; });
            await UpdateOrderStatuses(unitOfWork, failedOrders, o => o.intentos++);
        }

        private async Task<bool> proccessDocumentsInParallel(UnitOfWork unitOfWork, List<ProccessData> orders, DataRow firstRow)
        {
            const int maxParallelism = 10;
            var channel = Channel.CreateBounded<ProccessData>(new BoundedChannelOptions(maxParallelism)
            {
                FullMode = BoundedChannelFullMode.Wait,
            });

            var producer = Task.Run(async () =>
            {
                foreach (var order in orders)
                {
                    await channel.Writer.WriteAsync(order);
                }
                channel.Writer.Complete();
            });

            var consumers = Enumerable.Range(0, maxParallelism).Select(async _ =>
            {
                await foreach (var order in channel.Reader.ReadAllAsync())
                {
                    try
                    {
                        var response = await sendRequestToConnekta(firstRow, order.Data);
                        var responseBody = await response.Content.ReadAsStringAsync();
                        registerOrderResult(firstRow, order, response, responseBody);
                        Console.WriteLine(responseBody);
                    }
                    catch (Exception ex)
                    {
                        LogTransaction($"Error: se generó una excepción procesando la orden {order.Id}: {ex.Message}", DateTime.Now, false);
                        LogTransaction($"JSON de la orden {order.Id}: {order.Data}", DateTime.Now, false);
                        continue;
                    }
                }
            });
            await Task.WhenAll(producer, Task.WhenAll(consumers));

            await UpdateOrderStatuses(unitOfWork, successfulOrders, o => { o.id_estado++; o.intentos = 0; });
            await UpdateOrderStatuses(unitOfWork, failedOrders, o => o.intentos++);
            return true;
        }

        private void registerOrderResult(DataRow firstRow, ProccessData order, HttpResponseMessage response, string responseBody)
        {
            var orderId = order.Id.Replace("\"", "");
            if (response.IsSuccessStatusCode)
            {
                successfulOrders.Add(orderId);
                LogTransaction($"{firstRow["descripcion"]}: Orden {orderId} importada exitosamente!", DateTime.Now, true);
                Console.WriteLine($"{firstRow["descripcion"]}: Orden {orderId} importada exitosamente!");
            }
            else
            {
                var friendlyMessage = GetFriendlyErrorMessage(responseBody);

                failedOrders.Add(orderId);
                LogTransaction($"Error importando el conector {firstRow["descripcion"]} en la orden {orderId}: {friendlyMessage}", DateTime.Now, false);
                LogTransaction($"Detalle técnico del error ({orderId} - {firstRow["descripcion"]}): {responseBody}", DateTime.Now, false);

                Console.WriteLine($"Error importando {firstRow["descripcion"]} en orden {orderId}: {friendlyMessage}");
            }
        }

        private string GetFriendlyErrorMessage(string rawMessage)
        {
            if (string.IsNullOrWhiteSpace(rawMessage)) return "Error desconocido al importar la orden.";

            rawMessage = rawMessage.ToLower();

            if (rawMessage.Contains("La unidad de precio en el registro no existe"))
            {
                return "Posiblemente uno o más productos del pedido no tienen un código de barras igual al configurado en el ERP, o tiene un precio igual a 0.";
            }

            // Agrega más condiciones si aparecen nuevos errores frecuentes

            return "Se produjo un error al importar la orden. Revisa el detalle técnico para más información.";
        }

        private async Task UpdateOrderStatuses(UnitOfWork unitOfWork, IEnumerable<string> orderIds, Action<Ordenes> updateAction)
        {
            if (!orderIds.Any()) return;

            unitOfWork.DbContext.ChangeTracker.Clear();
            var orders = await unitOfWork.ordenes.WhereAsync(o => orderIds.Contains(o.id_orden.Replace("\"", "")));
            orders.ToList().ForEach(updateAction);

            await unitOfWork.ordenes.UpdateRangeAsync(orders);
            await unitOfWork.SaveChangesAsync();
        }
        private async Task UpdateOrderStatuses1(UnitOfWork unitOfWork, IEnumerable<string> orderIds, Action<Ordenes> updateAction)
        {
            if (!orderIds.Any()) return;

            const int batchSize = 1000; // Tamaño del lote
            var orders = (await unitOfWork.ordenes.WhereAsync(o => orderIds.Contains(o.id_orden.Replace("\"", "")))).ToList();

            foreach (var batch in orders.Chunk(batchSize)) // Divide automáticamente en lotes
            {
                batch.ToList().ForEach(updateAction); // Aplica la actualización a cada lote

                await unitOfWork.ordenes.UpdateRangeAsync(batch); // Guarda el lote
                await unitOfWork.SaveChangesAsync(); // Confirma cambios
                //_logger.LogInformation($"Guardado lote de {batch.Length} registros");
            }
        }

        private async Task<HttpResponseMessage> sendRequestToConnekta(DataRow firstRow, string json)
        {
            var endpoint = "/api/siesa/v3.1/conectoresimportar";
            var queryString = $"?idCompania={Configuracion.compania}&idSistema={Configuracion.sistemaModuloDinamico}&idDocumento={firstRow["idDocumento"]}&nombreDocumento={firstRow["descripcion"]}";

            Console.WriteLine($"Processing document: {firstRow["descripcion"]}");

            return await ConnektaApiClient.Post(json, endpoint, queryString, client.Options.BaseUrl!);
        }

        private void LogTransaction(string message, DateTime timestamp, bool success)
        {
            AgregarTransaccionLog(message, timestamp, success);
        }
    }
}
