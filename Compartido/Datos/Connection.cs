namespace Compartido.Datos
{
    public static class Connection
    {
        const string DBServer = "connektaqa.siesacloudservices.com";
        const string DBName = "Integracion-JyGTennis-Shopify";
        const string DBUser = "jcmejiae";
        const string DBPassword = "qzIY66$ySM5aKj8%7ld";
        public static string conn { get; set; } = $"Server={DBServer};Database={DBName};User Id={DBUser};Password={DBPassword};TrustServerCertificate=True;";

    }
}
