using Compartido.Configuraciones;
using Compartido.UnidadTrabajo;
using Shopify.Satelite.SqlData;

namespace Shopify.Satelite.ERP
{
    public class ErpProcess : Interfaces
    {
        ExecSqlData _sql = new();

        public async Task BulkProcess(UnitOfWork _unitOfWork, int idInterface, ExecSqlData _execSqlData, string proceso)
        {
            try
            {
                var conexion = _unitOfWork.GetConnectionString();
                var datos = await _execSqlData.ExecNonQueryAsync(conexion, idInterface);
                if (datos)
                    AgregarTransaccionLog($"Se cargo exitosamente: {proceso}", fechaInicioProceso, true);
                else
                    AgregarTransaccionLog($"Error al insertar: {proceso}", fechaInicioProceso, false);
            }
            catch (Exception ex)
            {
                AgregarTransaccionLog($"Error al insertar: {proceso}, error: {ex.InnerException?.Message ?? ex.Message}", fechaInicioProceso, false);
                throw;
            }

        }
    }
}
