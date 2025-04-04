namespace Compartido.Datos
{
    public static class Connection
    {
        const string DBServer = "connektaqa.siesacloudservices.com";
        const string DBName = "Integracion-Thermos-Shopify";
        const string DBUser = "ryarce";
        const string DBPassword = "8kwjm1Z1n7lX";
        public static string conn { get; set; } = $"Server={DBServer};Database={DBName};User Id={DBUser};Password={DBPassword};TrustServerCertificate=True;";

    }   
}