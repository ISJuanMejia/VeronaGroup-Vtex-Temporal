using Compartido.Configuraciones;
using System.Text;

namespace Compartido.Apis
{
    public class ShopifyApiClient : Interfaces
    {
        public string[] DataProcess { get; set; } = new string[2];
        public async Task<string> DataRequest(string Method, string Filter = "")
        {
            // Crear el cliente HTTP y configurar TLS
            using var client = new HttpClient
            {
                BaseAddress = new Uri($"{UrlTienda}/{VersionAPI}/")
            };

            // Configurar encabezados de la solicitud
            client.DefaultRequestHeaders.Add("Authorization",
                $"Basic {Convert.ToBase64String(Encoding.ASCII.GetBytes($"{APIKey}:{APISecretKey}"))}");
            client.DefaultRequestHeaders.Add("X-Shopify-Access-Token", APIAccessToken);
            client.DefaultRequestHeaders.Accept.Add(new System.Net.Http.Headers.MediaTypeWithQualityHeaderValue("application/json"));

            // Realizar la solicitud GET
            var response = await client.GetAsync($"{Method}{Filter}");

            // Asegurar que la solicitud fue exitosa
            response.EnsureSuccessStatusCode();

            // Leer la respuesta como cadena JSON
            var productosJson = await response.Content.ReadAsStringAsync();

            // Procesar los encabezados para obtener el enlace (si existe)
            if (response.Headers.TryGetValues("Link", out var links))
            {
                DataProcess[0] = links.First().Replace("<", "").Replace(">", "").Split(";")[0];
            }

            // Asignar el contenido JSON a DataProcess
            DataProcess[1] = productosJson;

            return productosJson;
        }
        public async Task<string[]> DataRequestURLAsync(string url)
        {
            using var client = new HttpClient();

            // Configurar autenticación y encabezados
            client.DefaultRequestHeaders.Add("Authorization",
                $"Basic {Convert.ToBase64String(Encoding.ASCII.GetBytes($"{APIKey}:{APISecretKey}"))}");
            client.DefaultRequestHeaders.Add("X-Shopify-Access-Token", APIAccessToken);
            client.DefaultRequestHeaders.Accept.Add(new System.Net.Http.Headers.MediaTypeWithQualityHeaderValue("application/json"));

            // Realizar la solicitud GET
            var response = await client.GetAsync(url);
            response.EnsureSuccessStatusCode();  // Lanza excepción si falla

            // Leer el contenido de la respuesta
            string jsonProducts = await response.Content.ReadAsStringAsync();
            string[] values = new string[2] { "", jsonProducts };

            // Procesar encabezados para obtener el enlace (si existe)
            if (response.Headers.TryGetValues("Link", out var links))
            {
                string[] linkSplit = links.First().Replace("<", "").Replace(">", "").Split(',');
                values[0] = linkSplit.Length > 1 ? linkSplit[1].Split(";")[0] : DBNull.Value.ToString();
            }

            return values;
        }

        public async Task<Tuple<string, string>> AddProductAsync(string json, string method = "products.json")
        {
            try
            {
                using var client = new HttpClient
                {
                    BaseAddress = new Uri($"{UrlTienda}/{VersionAPI}/")
                };

                // Configuración básica del cliente
                var credentials = Convert.ToBase64String(Encoding.ASCII.GetBytes($"{APIKey}:{APISecretKey}"));
                client.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Basic", credentials);
                client.DefaultRequestHeaders.Add("X-Shopify-Access-Token", APIAccessToken);

                // Configuración de la solicitud
                var content = new StringContent(json, Encoding.UTF8, "application/json");

                // Enviar la solicitud POST (usa la ruta relativa 'method')
                var response = await client.PostAsync(method, content);
                // Procesar la respuesta
                if (response.IsSuccessStatusCode)
                {
                    var responseContent = await response.Content.ReadAsStringAsync();
                    return Tuple.Create("Ok", responseContent);
                }
                else
                {
                    return Tuple.Create("Error", await response.Content.ReadAsStringAsync());
                }
            }
            catch (Exception ex)
            {
                Error.Append(ex.Message);
                return Tuple.Create("Error", ex.Message);
            }
        }

        public async Task<HttpResponseMessage> PostShopifyAsync(string method, string json)
        {
            using var client = new HttpClient { BaseAddress = new Uri($"{UrlTienda}/{VersionAPI}/") };
            client.DefaultRequestHeaders.Add("Authorization", $"Basic {Convert.ToBase64String(Encoding.ASCII.GetBytes($"{APIKey}:{APISecretKey}"))}");
            client.DefaultRequestHeaders.Add("X-Shopify-Access-Token", APIAccessToken);

            var content = new StringContent(json, Encoding.UTF8, "application/json");
            return await client.PostAsync(method, content);
        }

        public async Task<HttpResponseMessage> PutShopifyAsync(string method, string json)
        {
            using var client = new HttpClient { BaseAddress = new Uri($"{UrlTienda}/{VersionAPI}/") };
            client.DefaultRequestHeaders.Add("Authorization", $"Basic {Convert.ToBase64String(Encoding.ASCII.GetBytes($"{APIKey}:{APISecretKey}"))}");
            client.DefaultRequestHeaders.Add("X-Shopify-Access-Token", APIAccessToken);

            var content = new StringContent(json, Encoding.UTF8, "application/json");
            return await client.PutAsync(method, content);
        }

        public async Task<HttpResponseMessage> GetShopifyAsync(string method)
        {
            using var client = new HttpClient { BaseAddress = new Uri($"{UrlTienda}/{VersionAPI}/") };
            client.DefaultRequestHeaders.Add("Authorization", $"Basic {Convert.ToBase64String(Encoding.ASCII.GetBytes($"{APIKey}:{APISecretKey}"))}");
            client.DefaultRequestHeaders.Add("X-Shopify-Access-Token", APIAccessToken);

            return await client.GetAsync(method);
        }

        
    }
}
