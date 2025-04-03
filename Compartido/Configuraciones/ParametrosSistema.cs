using RestSharp;
using System.Net;
using static Compartido.Configuraciones.Respuesta;

namespace Compartido.Configuraciones
{
    public class ParametrosSistema:Interfaces
    {
        private Api _Api = new Api();
        public void DescargarConfiguracionesSistema()
        {
            var fechaInicioProceso = DateTime.Now;
            try
            {
                var requestParametros = client.Execute(_Api.RequestInsertGet($"/api/connekta/v3/parametrosporsistema?idCompania={compania}&idSistema={sistema}", Method.Get));
                if (requestParametros.StatusCode == HttpStatusCode.OK)
                {
                    WriteToFile(Path.Combine(Environment.CurrentDirectory, Configuracion.parametros), Seguridad.Encriptar(requestParametros.Content));
                    AgregarTransaccionLog(DescargaParametrosExitosa, fechaInicioProceso, true);
                    Console.WriteLine(DescargaParametrosExitosa);
                }
                else
                {
                    AgregarTransaccionLog($"ParametrosPorSistema: [{requestParametros.StatusCode}]-{requestParametros.Content}", fechaInicioProceso, false);
                }
                fechaInicioProceso = DateTime.Now;
                var requestQueries = client.Execute(_Api.RequestInsertGet($"/api/connekta/v3/interfacesqueriesporsistema?idCompania={compania}&idSistema={sistema}", Method.Get));
                if (requestQueries.StatusCode == HttpStatusCode.OK)
                {
                    WriteToFile(Path.Combine(Environment.CurrentDirectory, Configuracion.queries), Seguridad.Encriptar(requestQueries.Content));
                    AgregarTransaccionLog(DescargaQueriesExitosa, fechaInicioProceso, true);
                    Console.WriteLine(DescargaQueriesExitosa);
                }
                else
                {
                    AgregarTransaccionLog($"InterfacesQueriesPorSistema: [{requestQueries.StatusCode}]-{requestQueries.Content}", fechaInicioProceso, false);
                    Console.WriteLine($"InterfacesQueriesPorSistema: [{requestQueries.StatusCode}]-{requestQueries.Content}");
                }
            }
            catch
            {
                throw;
            }
        }

        private static void WriteToFile(string filePath, string data)
        {
            File.WriteAllText(filePath, data);
        }
    }
}
