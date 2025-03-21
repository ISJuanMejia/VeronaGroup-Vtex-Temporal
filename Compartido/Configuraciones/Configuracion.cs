namespace Compartido.Configuraciones
{
    public static class Configuracion
    {
        public static int compania = 7292;
        public static int sistema = 5;
        public static int sistemaModuloDinamico = 2;
        public static string conniKey         = "4f8132dfaec5be47f4177ce867053768";
        public static string conniToken       = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJodHRwOi8vc2NoZW1hcy54bWxzb2FwLm9yZy93cy8yMDA1LzA1L2lkZW50aXR5L2NsYWltcy9uYW1laWRlbnRpZmllciI6IjUzMmRiMmNiLWJiZGEtNDhiYS1iZDZjLWVhODc5NWZjMzRmYyIsImh0dHA6Ly9zY2hlbWFzLm1pY3Jvc29mdC5jb20vd3MvMjAwOC8wNi9pZGVudGl0eS9jbGFpbXMvcHJpbWFyeXNpZCI6IjA3ZmMzYjI5LWE1ODAtNGFiNy05MDFlLTY2MWMzNzc4Yzg2NyJ9.r9Vg1Z1okuJPK79QxD-45KslexDCpAUNL6pkTHXGZKQ";
        //public static string nombreConexionBD = "";
        //Valores fijos
        public static string parametros = "parametroSistema.encrypted";
        public static string queries    = "queriesSistema.encrypted";

        public enum AmbienteConnekta
        {
            Qa,
            Produccion
        }

        public static string Ambiente(AmbienteConnekta ambientesConnekta)
        {
            switch (ambientesConnekta)
            {
                case AmbienteConnekta.Qa: return "https://serviciosqa.siesacloud.com";

                default: return "https://servicios.siesacloud.com";
            }
        }
    }
}
