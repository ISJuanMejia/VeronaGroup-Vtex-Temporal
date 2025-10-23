using RestSharp;

namespace Compartido.Configuraciones
{
    public class Api : Interfaces
    {
        public RestRequest RequestInsertGet(string requestConnekta, Method method)
        {
            RestRequest request = new RestRequest(requestConnekta, method);
            request.AddHeader("IdCompania", compania.ToString());
            request.AddHeader("ConniKey", conniKey);
            request.AddHeader("ConniToken", conniToken);
            request.AddHeader("Content-Type", "application/json; charset=utf-8");

            return request;
        }

        public RestRequest RequestInsertGet(string requestConnekta, string body, Method method)
        {
            RestRequest request = new RestRequest(requestConnekta, method);
            request.AddHeader("IdCompania", compania.ToString());
            request.AddHeader("ConniKey", conniKey);
            request.AddHeader("ConniToken", conniToken);
            request.AddHeader("Content-Type", "application/json; charset=utf-8");
            request.AddParameter("application/json", body, ParameterType.RequestBody);

            return request;
        }
    }
}
