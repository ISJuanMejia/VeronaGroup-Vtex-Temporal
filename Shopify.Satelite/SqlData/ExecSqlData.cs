using Compartido.Configuraciones;
using System.Data;

namespace Shopify.Satelite.SqlData
{
    public class ExecSqlData : Interfaces
    {
        SqlDataAsync _sql = new();
        public async Task<List<string>> GetQueryTextAsync(string conexionEcommerce, int id_interface, bool isConexionIntegracion = false)
        {
            if (conexionEcommerce != null)
            {
                var queriesInterface = GetOflineInterfaceConfig(id_interface);
                if (queriesInterface?.Count() > 0)
                {
                    return await _sql.ExecuteQueryAsync(queriesInterface.FirstOrDefault()!.query, conexionEcommerce);
                }
                else
                {
                    AgregarTransaccionLog("Interface no encontrada", fechaInicioProceso, false);
                }

                return new List<string>();
            }
            else
            {
                AgregarTransaccionLog("Conexion con encontrada", fechaInicioProceso, false);
                return new List<string>();
            }
        }
        public async Task<DataTable> GetQueryDTAsync(string conexionEcommerce, int id_interface, bool isConexionIntegracion = false)
        {

            if (conexionEcommerce != null)
            {
                var queriesInterface = GetOflineInterfaceConfig(id_interface);

                if (queriesInterface?.Count() > 0)
                {
                    return await _sql.ExecuteQueryDTAsync(queriesInterface.FirstOrDefault()!.query, conexionEcommerce);
                }
                else
                {
                    AgregarTransaccionLog("Interface no encontrada", fechaInicioProceso, false);
                }

                return new DataTable();
            }
            else
            {
                AgregarTransaccionLog("Conexion con encontrada", fechaInicioProceso, false);
                return new DataTable();
            }
        }

        public async Task<DataTable> GetQueryDTAsync(string query, string conexion)
        {

            if (conexion != null)
            {
                return await _sql.ExecuteQueryDTAsync(query, conexion);
            }
            else
            {
                AgregarTransaccionLog("Conexion con encontrada", fechaInicioProceso, false);
                return new DataTable();
            }
        }
        public async Task<bool> ExecNonQueryAsync(string conexionEcommerce, int id_interface)
        {
            if (conexionEcommerce != null)
            {
                var queriesInterface = GetOflineInterfaceConfig(id_interface);

                if (queriesInterface?.Count() > 0)
                {
                    return await _sql.ExecuteNonQueryAsync(queriesInterface.FirstOrDefault()!.query, conexionEcommerce);
                    // return await _sql.ExecuteQueriesInParallelAsync(queriesInterface, Seguridad.DesEncriptar(conexion));
                }
                else
                {
                    AgregarTransaccionLog("Interface no encontrada", fechaInicioProceso, false);
                }

                return false;
            }
            else
            {
                AgregarTransaccionLog("Conexion con encontrada", fechaInicioProceso, false);
                return false;
            }
        }
        public async Task<DataSet> GetQueryDSAsync(string conexionEcommerce, int id_interface)
        {
            if (conexionEcommerce != null)
            {
                var queriesInterface = GetOflineInterfaceConfig(id_interface);
                if (queriesInterface?.Count() > 0)
                {
                    return await _sql.ExecuteQueriesInParallelAsync(queriesInterface, conexionEcommerce);
                    // return await _sql.ExecuteQueriesInParallelAsync(queriesInterface, Seguridad.DesEncriptar(conexion));
                }
                else
                {
                    AgregarTransaccionLog("Interface no encontrada", fechaInicioProceso, false);
                }

                return new DataSet();
            }
            else
            {
                AgregarTransaccionLog("Conexion con encontrada", fechaInicioProceso, false);
                return new DataSet(); ;
            }
        }
    }
}
