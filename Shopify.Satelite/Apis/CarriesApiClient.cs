namespace Shopify.Satelite.Apis
{
    public static class CarriesApiClient
    {
        public static async Task<HttpResponseMessage> CoordinadoraSoapPost(string xmlBody, string urlBase)
        {

            var client = new HttpClient();
            var request = new HttpRequestMessage(HttpMethod.Post, urlBase);
            var content = new StringContent(xmlBody);
            request.Content = content;
            var response = await client.SendAsync(request);
           // response.EnsureSuccessStatusCode();
            Console.WriteLine(await response.Content.ReadAsStringAsync());
            return response;
        }
    }
}
