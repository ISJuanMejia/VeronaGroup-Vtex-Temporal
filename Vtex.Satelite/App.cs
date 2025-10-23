using Compartido.Configuraciones;
using Compartido.Entidades.Configuraciones;
using Compartido.UnidadTrabajo;
using Vtex.Satelite.ERP;
using Vtex.Satelite.SqlData;
namespace Vtex.Satelite
{
    public class App
    {
        private readonly UnitOfWork _unitOfWork;
        int argumento;
        ParametrosSistema _parametrosSistema = new();
        //Interfaces _interfaces = new();
        ExecSqlData _execSqlData = new();
        Logs _logs = new();
        ConnektaProcess _connektaProcess = new();


        public App(UnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }
        public async Task Run(string[] args)
        {
            try
            {
                argumento = args.Length > 0 ? int.Parse(args[0]) : 0;
                // Verifica si se proporcionaron argumentos.
                if (argumento == 0)
                {
                    Console.WriteLine("Por favor, ingrese un número de interface:");
                    if (!int.TryParse(Console.ReadLine(), out argumento))
                    {
                        Console.WriteLine("El valor ingresado no es un número válido.");
                        return;
                    }
                }
                else
                {
                    // Intenta convertir el argumento recibido como parámetro.
                    if (!int.TryParse(args[0], out argumento))
                    {
                        Console.WriteLine("El argumento proporcionado no es un número válido.");
                        return;
                    }
                }
                if (argumento != 2503)
                {
                    _execSqlData.ObtenerPropiedades();
                }
                // _Interfaces.Obtener();
                switch (argumento)
                {
                    // Descarga los parámetros y queries necesarios para la integración con Connekta.
                    case 2503:
                        _parametrosSistema.DescargarConfiguracionesSistema();
                        break;

                    //  *   De Integración -> Connekta
                    // Obtiene las ubicaciones desde los maestros del ERP y las almacena en la base de datos de integración.
                    case 2504:
                        await _connektaProcess.Notificar(_unitOfWork, argumento, _execSqlData);
                        break;

                    default:
                        Console.WriteLine("Argumento no reconocido.");
                        break;
                }
            }
            catch (Exception)
            {
                Environment.Exit(1);
                throw;
            }
            finally
            {
                _unitOfWork.Dispose();
                _logs.GestionarLog(argumento);
                Environment.Exit(0);
            }

        }
    }
}
