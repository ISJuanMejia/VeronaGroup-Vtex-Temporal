namespace Compartido.Configuraciones
{
    public static class Configuracion
    {
        public static int compania = 6576;
        public static int sistema = 5;
        public static int sistemaModuloDinamico = 2;
        public static string conniKey         = "04ecc670a67fc7c3fdb3716dd253ae97";
        public static string conniToken       = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJodHRwOi8vc2NoZW1hcy54bWxzb2FwLm9yZy93cy8yMDA1LzA1L2lkZW50aXR5L2NsYWltcy9uYW1laWRlbnRpZmllciI6IjMyMjFiYmU0LTViYjAtNDU2NS1iN2NiLWQxM2RiMTJmYzNlYSIsImh0dHA6Ly9zY2hlbWFzLm1pY3Jvc29mdC5jb20vd3MvMjAwOC8wNi9pZGVudGl0eS9jbGFpbXMvcHJpbWFyeXNpZCI6IjM1YzAyODg3LTYzNDktNDMwNi05YTdlLWM4ZTFiNjIwMzZiZCJ9.hBuEFISh34fsy-uH1fiZec4KWquBP5bOKEpAMPa09Uw";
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
