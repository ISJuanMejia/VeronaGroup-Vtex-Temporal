using Compartido.Entidades.Configuraciones;
using Newtonsoft.Json;
using RestSharp;
using System.Text;
using System.Text.RegularExpressions;

namespace Compartido.Configuraciones
{
    public class Interfaces
    {
        public static StringBuilder Error = new StringBuilder();

        public static string? idCiaERP;
        public static string? UrlTienda;
        public static string? APIAccessToken;
        public static string? APIKey;
        public static string? APISecretKey;
        public static string? ObtenerProductos;
        public static string? VersionAPI;
        public static string? CoordinadoraUrlBase;
        public static int idInterface;

        public int compania = Configuracion.compania;
        public int sistema = Configuracion.sistema;
        public string conniKey = Configuracion.conniKey;
        public string conniToken = Configuracion.conniToken;
        public static string? idLog;
        public string? logFinal;

        public static DateTime fechaInicioProceso = DateTime.Now;
        public static List<Transaccion> _Transacciones = new List<Transaccion>();
        public GestionarLogRq? _GestionarLogRq;
        public RestClient client = new RestClient(Configuracion.Ambiente(Configuracion.AmbienteConnekta.Produccion));

        public List<Query> GetOflineInterfaceConfig(int id_interface)
        {
            var queriesSistemaEncrypted = File.ReadAllText(Path.Combine(Environment.CurrentDirectory, Configuracion.queries));
            var queriesSistema = Seguridad.DesEncriptar(queriesSistemaEncrypted);
            var _InterfacesQueriesPorSiestemaRs = JsonConvert.DeserializeObject<InterfacesQueriesPorSiestemaRs>(queriesSistema);
            return _InterfacesQueriesPorSiestemaRs!.detalle.FirstOrDefault(q => q.id == id_interface)?.querys?.Where(x => x.ejecutable == true).OrderBy(x => x.orderBy ?? 1).ToList()!;
        }

        public void ObtenerPropiedades()
        {
            try
            {
                var parametroSistemaEncrypted = File.ReadAllText(Path.Combine(Environment.CurrentDirectory, Configuracion.parametros));

                var parametroSistema = Seguridad.DesEncriptar(parametroSistemaEncrypted);

                var _ParametrosPorSistemaRs = JsonConvert.DeserializeObject<ParametrosPorSistemaRs>(parametroSistema);

                if (_ParametrosPorSistemaRs != null)
                {
                    LlenarPropiedades(_ParametrosPorSistemaRs.Detalle);
                }
            }
            catch
            {
                throw;
            }
        }
        private void LlenarPropiedades(DetalleParam detalle)
        {
            try
            {
                if (detalle != null)
                {
                    idCiaERP = detalle.Parametros.FirstOrDefault(c => c.Nombre == "IdCiaERP")?.Valor;
                    VersionAPI = detalle.Parametros.FirstOrDefault(c => c.Nombre == "VersionAPI")?.Valor?.TrimStart().TrimEnd();
                    UrlTienda = detalle.Parametros.FirstOrDefault(c => c.Nombre == "UrlTienda")?.Valor?.TrimStart().TrimEnd();
                    APIAccessToken = detalle.Parametros.FirstOrDefault(c => c.Nombre == "APIAccessToken")?.Valor?.TrimStart().TrimEnd();
                    APIKey = detalle.Parametros.FirstOrDefault(c => c.Nombre == "APIKey")?.Valor?.TrimStart().TrimEnd();
                    APISecretKey = detalle.Parametros.FirstOrDefault(c => c.Nombre == "APISecretKey")?.Valor?.TrimStart().TrimEnd();
                    ObtenerProductos = detalle.Parametros.FirstOrDefault(c => c.Nombre == "ObtenerProductos")?.Valor?.TrimStart().TrimEnd();
                    CoordinadoraUrlBase = detalle.Parametros.FirstOrDefault(c => c.Nombre == "CoordinadoraUrlBase")?.Valor?.TrimStart().TrimEnd();
                }
            }
            catch
            {
                throw;
            }

        }
        public void AgregarTransaccionLog(string descripcion, DateTime fecha_inicio, bool transaccion_exitosa)
        {
            _Transacciones.Add(new Transaccion
            {
                descripcion = EliminarCaracteresEspeciales(descripcion),
                fecha_inicio = fecha_inicio.ToUniversalTime(),
                fecha_fin = DateTime.Now.ToUniversalTime(),
                transaccion_exitosa = transaccion_exitosa
            });
        }
        private string EliminarCaracteresEspeciales(string mensaje)
        {
            return Regex.Replace(mensaje, "[\"'.{}\\r\\n]", " ");
        }
    }
}
