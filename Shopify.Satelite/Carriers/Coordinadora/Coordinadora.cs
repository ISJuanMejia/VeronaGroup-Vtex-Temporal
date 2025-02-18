using Compartido.UnidadTrabajo;
using RestSharp;

namespace Shopify.Satelite.Carriers
{
    internal class Coordinadora
    {
        private async Task<RestResponse> EjecutarRequest(string apiUrl, Method metodo, string xmlBody)
        {
            var client = new RestClient();
            var request = new RestRequest(apiUrl, metodo)
                .AddHeader("Content-Type", "text/xml")
                .AddHeader("SOAPAction", "https://sandbox.coordinadora.com/agw/ws/guias/1.6/server.php#Guias_generarGuia")
                .AddHeader("Accept", "text/xml");
            if (!string.IsNullOrEmpty(xmlBody))
                request.AddParameter("text/xml", xmlBody, ParameterType.RequestBody);
            return await client.ExecuteAsync(request);
        }
        public async Task GenearGuiaCoordinadora(UnitOfWork unitOfWork)

        {

            //    try

            //    {

            //        var conexion = _ParametrosPorSistemaRs.Detalle.Conexiones.Where(x => x.Descripcion == "Conexion Vtex Estandar").Select(x => x.Conexion).FirstOrDefault();

            //        if (conexion is null)
            //        {

            //            LogTransaccion($"Error no se encuentra confiugurada ninguna conexion con el nombre de: Conexion Vtex Estandar", false);

            //            return;

            //        }

            //        var resultQuerys = _InterfacesQueriesPorSiestemaRs.FirstOrDefault(q => q.ejecutable == true);

            //        if (resultQuerys?.query != null) await ExecuteQueryAsync(resultQuerys.query, Seguridad.DesEncriptar(conexion));

            //        var ordenes = (await unitOfWork.ordenes.IncludingAsync(e => e.Estado)).Where(o => o.intentos < 3
            //&& o.endpoint_connekta != null
            //&& o.orden_obj_erp != null
            //&& o.Estado.IntegraERP == false
            //&& o.Estado.descripcion == "Transportadora Por Integrar").ToList();

            //        if (!ordenes.Any())

            //        {

            //            LogTransaccion("No hay registros a procesar.", true);

            //            return;

            //        }

            //        var ordenesIds = ordenes.Select(o => o.id).ToList();

            //        var guiasExistentes = await unitOfWork.guiasTransportadoras.WhereAsync(g => ordenesIds.Contains(g.id_orden));

            //        if (guiasExistentes.Any())

            //        {

            //            await unitOfWork.guiasTransportadoras.RemoveRange(guiasExistentes);

            //            await unitOfWork.SaveChangesAsync();

            //        }

            //        var paquetes = ordenes.Select((orden, index) => new { orden, index })

            //            .GroupBy(x => x.index / 5)

            //            .Select(grupo => grupo.Select(x => x.orden).ToList());

            //        var retryPolicy = Policy.Handle<Exception>().WaitAndRetryAsync(5, retryAttempt => TimeSpan.FromSeconds(10),

            //            (exception, timeSpan, retryCount, context) =>

            //                LogTransaccion($"Error al procesar órdenes - Reintento {retryCount}: {exception.Message}", false));

            //        foreach (var paquete in paquetes)

            //        {

            //            var ordenesActualizadas = new List<Ordenes>();

            //            var guiasInsertar = new List<GuiasTransportadoras>();

            //            var tareas = paquete.Select(async orden =>

            //            {

            //                try

            //                {

            //                    var response = await EjecutarRequest(orden.endpoint_connekta, Method.Post, orden.orden_obj_erp);

            //                    lock (ordenesActualizadas)

            //                    {

            //                        if (response.StatusCode == HttpStatusCode.OK)

            //                        {

            //                            orden.fecha_creacion = DateTime.Now;

            //                            orden.id_estado++;

            //                            orden.intentos = 0;

            //                            orden.Estado = null;

            //                            orden.orden_obj_erp = null;

            //                            orden.endpoint_connekta = null;

            //                            DataSet dsResponse = DeserializeToDataSet(response.Content);

            //                            if (dsResponse.Tables.Count > 0)

            //                            {

            //                                var mainTable = dsResponse.Tables[3];

            //                                guiasInsertar.Add(new GuiasTransportadoras

            //                                {

            //                                    id_transportadora = 1,

            //                                    id_orden = orden.id,

            //                                    guia = mainTable.Rows[0]["pdf_guia"].ToString(),

            //                                    remision = mainTable.Rows[0]["codigo_remision"].ToString(),

            //                                    url = mainTable.Rows[0]["url_terceros"].ToString(),

            //                                    fecha_creacion = DateTime.Now,

            //                                    rotulo = null

            //                                });

            //                            }

            //                            LogTransaccion($"Guia generada {dsResponse.Tables[3].Rows[0]["codigo_remision"]} exitosamente para la orden {orden.id_orden} procesada exitosamente.", true);

            //                        }

            //                        else

            //                        {

            //                            orden.intentos++;

            //                            orden.fecha_creacion = DateTime.Now;

            //                            orden.Estado = null;

            //                            LogTransaccion($"Error la generar la guia para la {orden.id_orden} falló. Error: {response.Content}", false);

            //                        }

            //                        ordenesActualizadas.Add(orden);

            //                    }

            //                }

            //                catch (Exception ex)

            //                {

            //                    LogTransaccion($"Error al generar la guia de la orden {orden.id}: {ex.Message}", false);

            //                }

            //            });

            //            await Task.WhenAll(tareas);

            //            if (ordenesActualizadas.Any())

            //            {

            //                await retryPolicy.ExecuteAsync(async () =>

            //                {

            //                    await unitOfWork.guiasTransportadoras.AddRangeAsync(guiasInsertar);

            //                    await unitOfWork.ordenes.UpdateRangeAsync(ordenesActualizadas);

            //                    await unitOfWork.SaveChangesAsync();

            //                });

            //            }

            //        }

            //    }

            //    catch (Exception ex)

            //    {

            //        LogTransaccion($"Error al generar las guias: {ex.Message}", false);

            //    }

        }

    }
}
