using Compartido.Configuraciones;
using Compartido.Entidades.Configuraciones;
using Compartido.UnidadTrabajo;
using Shopify.Satelite.Carriers;
using Shopify.Satelite.ERP;
using Shopify.Satelite.SqlData;
namespace Shopify.Satelite
{
    public class App
    {
        private readonly UnitOfWork _unitOfWork;
        int argumento;
        Products.Products _products = new();
        ParametrosSistema _parametrosSistema = new();
        //Interfaces _interfaces = new();
        ExecSqlData _execSqlData = new();
        Logs _logs = new();
        SendERP _erpWebServicesProcess = new();
        ErpProcess _erpProcess = new();
        CarriesProccess _carriesProccess = new();
        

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
                    case 2503:
                        _parametrosSistema.DescargarConfiguracionesSistema();
                        break;

                    case 2496: //Descargar productos
                        await _products.ProductRequest(_unitOfWork);
                        break;

                    case 2500:
                        await _products.ProductAdd(_unitOfWork, _execSqlData, argumento);
                        break;

                    case 2035:
                        _parametrosSistema.DescargarConfiguracionesSistema();
                        await _erpWebServicesProcess.syncErp(_unitOfWork, _execSqlData, argumento);
                        break;
                            
                    //ubicacion geografica siesa
                    case 3103:
                        await _erpProcess.BulkProcess(_unitOfWork, argumento, _execSqlData, "Carga locaciones desde siesa");
                        break;

                    //inventario  siesa
                    case 2501:
                        await _erpProcess.BulkProcess(_unitOfWork, argumento, _execSqlData,"Carga inventario desde siesa");
                        break;

                    //precios  siesa
                    case 2505:
                        await _erpProcess.BulkProcess(_unitOfWork, argumento, _execSqlData, "Carga precios desde siesa");
                        break;

                    //Actualiza inventario sh
                    case 2497:
                        await _products.InventoryUpdate(_unitOfWork);
                        break;
                        //actualiza precios
                    case 2499:
                        await _products.PriceUpdate(_unitOfWork);
                        break;

                    case 2502:
                        await _carriesProccess.CoordinadoraShippingProccess(_unitOfWork, _execSqlData,argumento);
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
