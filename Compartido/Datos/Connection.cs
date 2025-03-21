namespace Compartido.Datos
{
    public static class Connection
    {
        const string DBName = "Integracion-MariaSalome-Shopify";
        public static string conn { get; set; } = $"Server=connektaqa.siesacloudservices.com;Database={DBName};User Id=ryarce;Password=8kwjm1Z1n7lX;TrustServerCertificate=True;";

    }
}
