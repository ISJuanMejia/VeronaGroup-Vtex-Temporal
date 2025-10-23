using Compartido.Configuraciones;
using Compartido.UnidadTrabajo;
using Vtex.Satelite.SqlData;

namespace Vtex.Satelite.ERP
{
    public class ConnektaProcess : Interfaces
    {
        ExecSqlData _sql = new();

        public async Task Notificar(UnitOfWork _unitOfWork, int idInterface, ExecSqlData _execSqlData)
        {
            try
            {
                var conexion = _unitOfWork.GetConnectionString();
                var datos = await _execSqlData.ExecNonQueryAsync(conexion, idInterface);
                // TODO
            }
            catch (Exception ex)
            {
                AgregarTransaccionLog($"Error: {ex.InnerException?.Message ?? ex.Message}", fechaInicioProceso, false);
                throw;
            }

        }
    }
}
