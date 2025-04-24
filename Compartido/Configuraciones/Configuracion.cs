namespace Compartido.Configuraciones
{
    public static class Configuracion
    {
        public static int compania = 6642;
        public static int sistema = 5;
        public static int sistemaModuloDinamico = 2;
        // public static string conniKey         = "a75d52c6ef43485bc0a90ac860b79f07"; //QA
        public static string conniKey         = "de3fa3459dcc3ca5dbe15d66330a957a";
        // public static string conniToken       = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJodHRwOi8vc2NoZW1hcy54bWxzb2FwLm9yZy93cy8yMDA1LzA1L2lkZW50aXR5L2NsYWltcy9uYW1laWRlbnRpZmllciI6ImIzNmFiMTNiLWYyYTktNGNiNi1hZTZlLWJhZDVjMGQ3OGFlMyIsImh0dHA6Ly9zY2hlbWFzLm1pY3Jvc29mdC5jb20vd3MvMjAwOC8wNi9pZGVudGl0eS9jbGFpbXMvcHJpbWFyeXNpZCI6IjJiNzk1ZjhiLThjNGQtNGJhNy1hYWM0LWI2NWMyYTIwMTI3NyJ9.wxhset6bOkqh6R3G02D4n_MRq6YkSCqJT3Oy5Sm-D70"; //QA
        public static string conniToken       = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJodHRwOi8vc2NoZW1hcy54bWxzb2FwLm9yZy93cy8yMDA1LzA1L2lkZW50aXR5L2NsYWltcy9uYW1laWRlbnRpZmllciI6ImIzNmFiMTNiLWYyYTktNGNiNi1hZTZlLWJhZDVjMGQ3OGFlMyIsImh0dHA6Ly9zY2hlbWFzLm1pY3Jvc29mdC5jb20vd3MvMjAwOC8wNi9pZGVudGl0eS9jbGFpbXMvcHJpbWFyeXNpZCI6ImMyZThlY2RmLWUzZWMtNDJmYy1iODkyLWRlYThlYmQ3MzYzNCJ9.qVFbMCztFqwCoeu-3C55XlljodIvY9KH8tuIOLZg1GM";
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
