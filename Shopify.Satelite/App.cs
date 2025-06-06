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
                    // Descarga los parámetros y queries necesarios para la integración con Connekta.
                    case 2503:
                        _parametrosSistema.DescargarConfiguracionesSistema();
                        break;

                    //  *   De Siesa -> Integración
                    // Obtiene las ubicaciones desde los maestros del ERP y las almacena en la base de datos de integración.
                    case 2504:
                        await _erpProcess.BulkProcess(_unitOfWork, argumento, _execSqlData, "Carga locaciones desde siesa");
                        break;

                    //Obtener el inventario de los items y sus extenciones desde el ERP
                    case 3626:
                        await _products.InventoryDownload(_unitOfWork, _execSqlData, argumento);
                        break;

                    //Obtener los precios de los items y sus extenciones desde el ERP
                    case 2505:
                        await _erpProcess.BulkProcess(_unitOfWork, argumento, _execSqlData, "Carga precios desde siesa");
                        break;

                    //  *   De Shopify -> Integración
                    //Obtener los productos y sus variantes desde Shopify hacía la base de datos de la integración
                    case 2496:
                        await _products.ProductRequest(_unitOfWork);
                        break;


                    //  *   De integración -> Siesa
                    //Ejecuta peticiones desde la Base de datos de la integración hacía Connekta
                    case 2498:
                        await _erpWebServicesProcess.syncErp(_unitOfWork, _execSqlData, argumento);
                        break;

                    //  *   De integración -> Shopify
                    //Crear productos desde el ERP hacía Shopify
                    case 2500:
                        await _products.ProductAdd(_unitOfWork, _execSqlData, argumento);
                        break;

                    //Actualiza el inventario de productos y variantes desde la base de datos de la integración hacía Shopify
                    case 2497:
                        await _products.InventoryUpdate(_unitOfWork);
                        break;

                    //Actualiza los precios de los productos y variantes desde la base de datos de la integración hacía Shopify
                    case 2499:
                        await _products.PriceUpdate(_unitOfWork);
                        break;


                    //  *   De integración -> Coordinadora
                    //Integra los pedidos de Shopify con Coordinadora
                    case 2502:
                        await _carriesProccess.CoordinadoraShippingProccess(_unitOfWork, _execSqlData, argumento);
                        break;


                    //  *   General
                    //Reinicia el número de intentos de los productos que no se han podido sincronizar
                    case 5068:
                        await _products.ResetAttempts(_unitOfWork);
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
