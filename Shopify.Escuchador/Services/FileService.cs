namespace Shopify.Escuchador.Services
{
    public  class FileService
    {
        private  readonly IWebHostEnvironment _environment;

        public  FileService(IWebHostEnvironment environment)
        {
            _environment = environment;
        }

        public void CreateFileInRoot(string fileName, string content)
        {
            // Obtiene la ruta raíz del proyecto
            string rootPath = _environment.ContentRootPath;

            // Construye la ruta completa para la carpeta "webhook"
            string directoryPath = Path.Combine(rootPath, "log");

            // Construye la ruta completa para el archivo
            string filePath = Path.Combine(directoryPath, fileName);

            // Verifica si la carpeta "webhook" existe; si no, la crea
            if (!Directory.Exists(directoryPath))
            {
                Directory.CreateDirectory(directoryPath);
            }

            // Escribe el contenido en el archivo (sobrescribe si ya existe)
            File.WriteAllText(filePath, content);
        }
    }
}
