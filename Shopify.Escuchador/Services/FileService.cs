namespace Shopify.Escuchador.Services
{
    public  class FileService
    {
        private  readonly IWebHostEnvironment _environment;

        public  FileService(IWebHostEnvironment environment)
        {
            _environment = environment;
        }

        public async Task CreateFileInRoot(string fileName, string content)
        {
            // Obtiene la ruta raíz del proyecto
            string rootPath = _environment.ContentRootPath;

            // Construye la ruta completa para la carpeta "log"
            string directoryPath = Path.Combine(rootPath, "log");

            // Construye la ruta completa para el archivo
            string filePath = Path.Combine(directoryPath, fileName);

            // Verifica si la carpeta "log" existe; si no, la crea
            if (!Directory.Exists(directoryPath))
            {
                Directory.CreateDirectory(directoryPath);
            }

            // Escribe el contenido en el archivo de forma asíncrona
            await File.WriteAllTextAsync(filePath, content);
        }
    }
}
