namespace Compartido.Datos
{
    public static class Connection
    {
        /*const string DBServer = "connektaqa.siesacloudservices.com"; // QA */
        /*const string DBName = "Integracion-Thermos-Shopify"; //QA */
        /*const string DBUser = "ryarce"; //QA */
        /*const string DBPassword = "8kwjm1Z1n7lX"; //QA*/
        const string DBServer = "awsdbinterfaces.siesacloud.com,20446"; // PROD
        const string DBName = "Integracion-Thermos-Shopify"; //PROD
        const string DBUser = "connektadbecom"; //PROD
        const string DBPassword = "6nte4fac3syEc0m*m3rc3"; //PROD
        public static string conn { get; set; } = $"Server={DBServer};Database={DBName};User Id={DBUser};Password={DBPassword};TrustServerCertificate=True;";

    }   
}