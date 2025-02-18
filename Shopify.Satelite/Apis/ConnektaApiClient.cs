using Compartido.Configuraciones;

namespace Shopify.Satelite.Apis
{
    public static class ConnektaApiClient
    {
        public static async Task<HttpResponseMessage> Post(string json, string endpoint, string queryString,Uri urlBase)
        {
            //var urlBase = Configuracion.Ambiente(Configuracion.AmbienteConnekta.Produccion);
            string fullUrl = $"{urlBase}{endpoint}{queryString}";
            var client = new HttpClient();
            using var request = new HttpRequestMessage(HttpMethod.Post, fullUrl);
            request.Headers.Add("ConniKey", Configuracion.conniKey);
            request.Headers.Add("ConniToken", Configuracion.conniToken);
            request.Content = new StringContent(json, System.Text.Encoding.UTF8, "application/json");
            var response = await client.SendAsync(request);
            return response;
        }
    }


}
